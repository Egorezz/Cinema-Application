import 'dart:async';
import 'dart:developer';
import 'dart:js_interop';
import 'dart:math' show max;
import 'dart:ui_web' as ui_web;

import 'package:cinema_app/features/player/data/engine/buffered_ranges.dart';
import 'package:cinema_app/features/player/data/engine/hls_interop.dart';
import 'package:cinema_app/features/player/data/engine/hls_script_loader.dart';
import 'package:cinema_app/features/player/data/engine/preview_frame_fit.dart';
import 'package:cinema_app/features/player/data/platform/apple_touch_device.dart';
import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/services/frame_preview_engine.dart';
import 'package:web/web.dart';

class PlatformFramePreviewEngineImpl implements FramePreviewEngine {
  PlatformFramePreviewEngineImpl({this._loader = const HlsScriptLoader()})
    : viewParams = 'cinema-seek-preview-${_nextViewId++}' {
    _configureVideo();
    _registerViewFactory();
    _videos[viewParams] = _video;
    _video
      ..addEventListener('loadedmetadata', _metadataListener)
      ..addEventListener('progress', _progressListener)
      ..addEventListener('resize', _resizeListener)
      ..addEventListener('seeked', _seekedListener)
      ..addEventListener('error', _errorListener);
  }

  static const _hlsMimeType = 'application/vnd.apple.mpegurl';
  static const _viewType = 'cinema-seek-preview';
  static const _endMarginSeconds = 0.1;
  static const _seekToleranceSeconds = 0.5;
  static final Map<String, HTMLVideoElement> _videos = {};
  static bool _isViewFactoryRegistered = false;
  static int _nextViewId = 0;

  final HlsScriptLoader _loader;
  final HTMLVideoElement _video = HTMLVideoElement();
  late final JSFunction _metadataListener = ((Event _) => _onMetadata()).toJS;
  late final JSFunction _progressListener = ((
    Event _,
  ) => _reportProgress()).toJS;
  late final JSFunction _resizeListener = ((Event _) => _updateFit()).toJS;
  late final JSFunction _seekedListener = ((Event _) => _onSeeked()).toJS;
  late final JSFunction _errorListener = ((Event _) => _onVideoError()).toJS;
  final StreamController<void> _progress = StreamController.broadcast(
    sync: true,
  );
  Hls? _hls;
  Completer<Duration?>? _pending;
  double _pendingSeconds = 0;
  double? _gapExitSeconds;
  bool _hasRepeatedSeek = false;
  int _openGeneration = 0;
  bool _isOpen = false;
  bool _hasFailed = false;
  bool _disposed = false;

  @override
  bool get isSupported => !AppleTouchDevice.isDetected;

  @override
  String get viewType => _viewType;

  @override
  final String viewParams;

  @override
  Stream<void> get progress => _progress.stream;

  @override
  void open(VideoSource source) {
    if (_disposed) return;
    release();
    _isOpen = true;
    switch (source.format) {
      case VideoFormat.mp4:
        _video.src = source.url.toString();
      case VideoFormat.hls:
        unawaited(_openHls(source.url, _openGeneration));
    }
  }

  @override
  Future<Duration?> showFrame(Duration position) {
    _completePending(null);
    if (!_isOpen || _hasFailed) return Future.value();
    final pending = Completer<Duration?>();
    _pending = pending;
    _pendingSeconds = position.inMilliseconds / 1000;
    _gapExitSeconds = null;
    _hasRepeatedSeek = false;
    if (_video.readyState >= HTMLMediaElement.HAVE_METADATA) _seekToPending();
    return pending.future;
  }

  @override
  void release() {
    _openGeneration++;
    _isOpen = false;
    _hasFailed = false;
    _completePending(null);
    _hls?.destroy();
    _hls = null;
    _video
      ..removeAttribute('src')
      ..load();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _video
      ..removeEventListener('loadedmetadata', _metadataListener)
      ..removeEventListener('progress', _progressListener)
      ..removeEventListener('resize', _resizeListener)
      ..removeEventListener('seeked', _seekedListener)
      ..removeEventListener('error', _errorListener);
    _videos.remove(viewParams);
    release();
    await _progress.close();
  }

  Future<void> _openHls(Uri url, int generation) async {
    try {
      await _loader.ensureLoaded();
      if (generation != _openGeneration) return;
      if (Hls.isSupported()) {
        _attachHls(url, generation);
      } else if (_video.canPlayType(_hlsMimeType).isNotEmpty) {
        _video.src = url.toString();
      } else {
        _fail('HLS is not supported');
      }
    } on Object catch (error) {
      if (generation != _openGeneration) return;
      _fail('hls.js is unavailable: $error');
    }
  }

  void _attachHls(Uri url, int generation) {
    final hls = Hls(
      HlsConfig(
        autoStartLoad: false,
        maxBufferLength: 1,
        maxMaxBufferLength: 1,
        maxBufferSize: 0,
        backBufferLength: 0,
      ),
    );
    _hls = hls;
    hls
      ..on(
        Hls.events.manifestParsed,
        ((JSString _, JSAny? _) {
          if (generation != _openGeneration) return;
          hls
            ..loadLevel = 0
            ..startLoad(_pending == null ? 0 : _pendingSeconds);
        }).toJS,
      )
      ..on(
        Hls.events.fragBuffered,
        ((JSString _, JSAny? _) {
          if (generation != _openGeneration) return;
          _reportProgress();
          _skipGap();
        }).toJS,
      )
      ..on(
        Hls.events.error,
        ((JSString _, HlsErrorData data) {
          if (generation == _openGeneration) _onHlsError(data);
        }).toJS,
      )
      ..loadSource(url.toString())
      ..attachMedia(_video);
  }

  static void _registerViewFactory() {
    if (_isViewFactoryRegistered) return;
    _isViewFactoryRegistered = true;
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId, {Object? params}) => _videos[params] ?? HTMLDivElement(),
    );
  }

  void _configureVideo() {
    _video
      ..muted = true
      ..playsInline = true
      ..controls = false
      ..preload = 'metadata';
    _video.style
      ..width = '100%'
      ..height = '100%'
      ..background = 'black'
      ..setProperty('pointer-events', 'none');
    _updateFit();
  }

  void _updateFit() {
    final fit = PreviewFrameFit.fromVideoSize(
      _video.videoWidth,
      _video.videoHeight,
    );
    _video.style.setProperty('object-fit', fit.name);
  }

  void _onMetadata() {
    _reportProgress();
    _updateFit();
    _seekToPending();
  }

  void _reportProgress() {
    if (_isOpen) _progress.add(null);
  }

  double get _targetSeconds {
    final gapExit = _gapExitSeconds;
    if (gapExit != null) return gapExit;
    final duration = _video.duration;
    if (!duration.isFinite) return max(0, _pendingSeconds);
    return _pendingSeconds
        .clamp(0, max(0, duration - _endMarginSeconds))
        .toDouble();
  }

  void _seekToPending() {
    if (_pending == null) return;
    _video.currentTime = _targetSeconds;
    _skipGap();
  }

  void _skipGap() {
    if (_pending == null || !_video.seeking || _gapExitSeconds != null) return;
    final target = _targetSeconds;
    final segment = _segmentAt(target);
    if (segment == null) return;
    final exit = _bufferedRanges.gapExit(target, segment: segment);
    if (exit == null) return;
    _gapExitSeconds = exit;
    _video.currentTime = exit;
  }

  TimeRange? _segmentAt(double target) {
    final hls = _hls;
    if (hls == null) return null;
    final details = hls.levels.toDart.elementAtOrNull(hls.loadLevel)?.details;
    if (details == null) return null;
    for (final fragment in details.fragments.toDart) {
      final end = fragment.start + fragment.duration;
      if (fragment.start <= target && target < end) {
        return (start: fragment.start, end: end);
      }
    }
    return null;
  }

  BufferedRanges get _bufferedRanges {
    final buffered = _video.buffered;
    return BufferedRanges([
      for (var i = 0; i < buffered.length; i++)
        (start: buffered.start(i), end: buffered.end(i)),
    ]);
  }

  void _onSeeked() {
    if (_pending == null || _video.seeking) return;
    final current = _video.currentTime;
    final isAway = (current - _targetSeconds).abs() > _seekToleranceSeconds;
    if (isAway && !_hasRepeatedSeek) {
      _hasRepeatedSeek = true;
      _seekToPending();
      return;
    }
    _completePending(Duration(milliseconds: (current * 1000).round()));
  }

  void _onVideoError() =>
      _fail('video error: ${_video.error?.code} ${_video.error?.message}');

  void _onHlsError(HlsErrorData data) {
    final message = 'hls.js error: ${data.type} ${data.details}';
    if (data.fatal ?? false) {
      _fail(message);
      return;
    }
    log('seek preview: $message', name: 'player');
  }

  void _fail(String reason) {
    if (!_isOpen) return;
    log('seek preview failed: $reason', name: 'player');
    _hasFailed = true;
    _completePending(null);
  }

  void _completePending(Duration? shown) {
    final pending = _pending;
    _pending = null;
    pending?.complete(shown);
  }
}
