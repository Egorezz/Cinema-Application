import 'dart:async';
import 'dart:developer';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:cinema_app/features/player/data/engine/hls_interop.dart';
import 'package:cinema_app/features/player/data/engine/hls_script_loader.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/domain/services/playback_engine.dart';
import 'package:web/web.dart';

class PlatformPlaybackEngineImpl implements PlaybackEngine {
  PlatformPlaybackEngineImpl({this._loader = const HlsScriptLoader()})
    : viewParams = 'cinema-player-${_nextViewId++}' {
    _configureVideo();
    _registerViewFactory();
    _videos[viewParams] = _video;
    _listen();
  }

  static const _hlsMimeType = 'application/vnd.apple.mpegurl';
  static const _bufferingOn = {'loadstart', 'waiting', 'seeking'};
  static const _bufferingOff = {'playing', 'canplay', 'seeked', 'pause'};
  static const _events = [
    'play',
    'pause',
    'playing',
    'waiting',
    'seeking',
    'seeked',
    'canplay',
    'timeupdate',
    'durationchange',
    'progress',
    'volumechange',
    'loadstart',
  ];
  static const _viewType = 'cinema-player';
  static const _nativeFullscreenMethod = 'webkitEnterFullscreen';
  static final _appleMobileAgent = RegExp('iPhone|iPad|iPod');
  static final Map<String, HTMLVideoElement> _videos = {};
  static bool _isViewFactoryRegistered = false;
  static int _nextViewId = 0;

  final HlsScriptLoader _loader;
  final HTMLVideoElement _video = HTMLVideoElement();
  final _snapshots = StreamController<PlaybackSnapshot>.broadcast();
  final _failures = StreamController<PlayerPlaybackFailure>.broadcast();
  final Map<String, JSFunction> _listeners = {};
  late final JSFunction _errorListener = _onVideoError.toJS;
  Hls? _hls;
  bool _isBuffering = true;
  PlaybackSnapshot _snapshot = const PlaybackSnapshot();
  bool _disposed = false;

  @override
  String get viewType => _viewType;

  @override
  final String viewParams;

  @override
  bool get canControlVolume => !_isAppleTouchDevice;

  @override
  bool get canEnterNativeFullscreen =>
      _isAppleTouchDevice && _video.has(_nativeFullscreenMethod);

  @override
  Stream<PlaybackSnapshot> get snapshots => _snapshots.stream;

  @override
  Stream<PlayerPlaybackFailure> get failures => _failures.stream;

  @override
  Future<void> load(VideoSource source) async {
    _destroyHls();
    _isBuffering = true;
    _publish();
    switch (source.format) {
      case VideoFormat.mp4:
        _video.src = source.url.toString();
      case VideoFormat.hls:
        await _loadHls(source.url);
    }
  }

  @override
  Future<void> play() async {
    try {
      await _video.play().toDart;
    } on Object catch (error) {
      log('play() was not started: $error', name: 'player');
    }
  }

  @override
  void pause() => _video.pause();

  @override
  void seek(Duration position) =>
      _video.currentTime = position.inMilliseconds / 1000;

  @override
  void setVolume(double volume) => _video.volume = volume;

  @override
  void setMuted({required bool muted}) => _video.muted = muted;

  @override
  void enterNativeFullscreen() {
    if (!canEnterNativeFullscreen) return;
    if (_video.readyState < HTMLMediaElement.HAVE_METADATA) return;
    try {
      _video.callMethod<JSAny?>(_nativeFullscreenMethod.toJS);
    } on Object catch (error) {
      log('native fullscreen was not opened: $error', name: 'player');
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final MapEntry(:key, :value) in _listeners.entries) {
      _video.removeEventListener(key, value);
    }
    _listeners.clear();
    _videos.remove(viewParams);
    _video.removeEventListener('error', _errorListener);
    _destroyHls();
    _video
      ..pause()
      ..removeAttribute('src')
      ..load();
    await Future.wait([_snapshots.close(), _failures.close()]);
  }

  Future<void> _loadHls(Uri url) async {
    try {
      await _loader.ensureLoaded();
    } on Object catch (error) {
      log('hls.js is unavailable', name: 'player', error: error);
      _fail();
      return;
    }
    if (_disposed) return;
    _destroyHls();
    if (Hls.isSupported()) {
      final hls = Hls()
        ..on(Hls.events.error, _onHlsError.toJS)
        ..loadSource(url.toString())
        ..attachMedia(_video);
      _hls = hls;
    } else if (_video.canPlayType(_hlsMimeType).isNotEmpty) {
      _video.src = url.toString();
    } else {
      _fail();
    }
  }

  static void _registerViewFactory() {
    if (_isViewFactoryRegistered) return;
    _isViewFactoryRegistered = true;
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId, {Object? params}) => _videos[params] ?? HTMLDivElement(),
    );
  }

  static bool get _isAppleTouchDevice {
    final userAgent = window.navigator.userAgent;
    if (_appleMobileAgent.hasMatch(userAgent)) return true;
    return userAgent.contains('Macintosh') &&
        window.navigator.maxTouchPoints > 1;
  }

  void _configureVideo() {
    _video
      ..playsInline = true
      ..controls = false
      ..preload = 'auto';
    _video.style
      ..width = '100%'
      ..height = '100%'
      ..setProperty('object-fit', 'contain')
      ..background = 'black'
      ..setProperty('pointer-events', 'none');
  }

  void _listen() {
    for (final type in _events) {
      final listener = ((Event _) => _onVideoEvent(type)).toJS;
      _listeners[type] = listener;
      _video.addEventListener(type, listener);
    }
    _video.addEventListener('error', _errorListener);
  }

  void _onVideoEvent(String type) {
    if (_bufferingOn.contains(type)) _isBuffering = true;
    if (_bufferingOff.contains(type)) _isBuffering = false;
    _publish();
  }

  void _onVideoError(Event event) {
    log(
      'video error: ${_video.error?.code} ${_video.error?.message}',
      name: 'player',
    );
    _fail();
  }

  void _onHlsError(JSString event, HlsErrorData data) {
    final fatal = data.fatal ?? false;
    log(
      'hls.js error: ${data.type} ${data.details} fatal=$fatal',
      name: 'player',
    );
    if (fatal) _fail();
  }

  void _fail() {
    if (_disposed) return;
    _failures.add(const PlayerPlaybackFailure());
  }

  void _destroyHls() {
    _hls?.destroy();
    _hls = null;
  }

  void _publish() {
    if (_disposed) return;
    final position = _seconds(_video.currentTime);
    final next = PlaybackSnapshot(
      isPlaying: !_video.paused,
      isBuffering: _isBuffering,
      position: position,
      duration: _seconds(_video.duration),
      bufferedEnd: _bufferedEnd(),
      volume: _video.volume,
      isMuted: _video.muted,
    );
    if (next == _snapshot) return;
    _snapshot = next;
    _snapshots.add(next);
  }

  Duration _bufferedEnd() {
    final ranges = _video.buffered;
    final current = _video.currentTime;
    for (var i = 0; i < ranges.length; i++) {
      if (ranges.start(i) <= current && current <= ranges.end(i)) {
        return _seconds(ranges.end(i));
      }
    }
    return _seconds(current);
  }

  Duration _seconds(num value) {
    if (value.isNaN || value.isInfinite || value < 0) return Duration.zero;
    return Duration(milliseconds: (value * 1000).round());
  }
}
