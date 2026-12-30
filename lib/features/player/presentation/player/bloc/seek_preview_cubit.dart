import 'dart:async';

import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/services/frame_preview_engine.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SeekPreviewCubit extends Cubit<SeekPreviewState> {
  SeekPreviewCubit({required this._engine}) : super(const SeekPreviewState()) {
    _progressSubscription = _engine.progress.listen((_) => _onProgress());
  }

  static const requestDelay = Duration(milliseconds: 120);
  static const frameTimeout = Duration(seconds: 10);
  static const maxFrameWait = Duration(seconds: 30);
  static const maxFrameDrift = Duration(seconds: 4);

  final FramePreviewEngine _engine;
  late final StreamSubscription<void> _progressSubscription;
  VideoSource? _source;
  Timer? _requestTimer;
  Timer? _answerTimer;
  Timer? _frameWaitTimer;
  int _generation = 0;
  bool _isOpen = false;
  bool _hasFailed = false;
  bool _hasReopened = false;
  int? _shownSecond;
  int? _targetSecond;

  String get viewType => _engine.viewType;

  Object get viewParams => _engine.viewParams;

  void setSource(VideoSource? source) {
    if (source == _source) return;
    _cancelRequest();
    _releaseEngine();
    _source = source;
    _hasFailed = false;
    _hasReopened = false;
    _shownSecond = null;
    _targetSecond = null;
    emit(const SeekPreviewState());
  }

  void show(Duration position) {
    final source = _source;
    if (source == null) return;
    emit(
      SeekPreviewState(position: position, frame: _frameFor(position, source)),
    );
  }

  void hide() {
    _cancelRequest();
    _stopAnswerTimer();
    _targetSecond = null;
    _hasFailed = false;
    _hasReopened = false;
    emit(const SeekPreviewState());
  }

  SeekPreviewFrame _frameFor(Duration position, VideoSource source) {
    if (!_engine.isSupported || _hasFailed) return SeekPreviewFrame.unavailable;
    final second = (position.inMilliseconds / 1000).round();
    if (second == _shownSecond) {
      _cancelRequest();
      _targetSecond = second;
      return SeekPreviewFrame.ready;
    }
    if (second == _targetSecond) return state.frame;
    _cancelRequest();
    _targetSecond = second;
    final generation = _generation;
    _requestTimer = Timer(
      requestDelay,
      () => unawaited(_request(source, second, generation)),
    );
    return SeekPreviewFrame.loading;
  }

  Future<void> _request(VideoSource source, int second, int generation) async {
    _shownSecond = null;
    final target = Duration(seconds: second);
    final wasOpen = _isOpen;
    var shown = await _requestFrame(source, target);
    if (!_isCurrent(generation)) return;
    if (shown == null && wasOpen && !_hasReopened) {
      _hasReopened = true;
      _releaseEngine();
      shown = await _requestFrame(source, target);
      if (!_isCurrent(generation)) return;
    }
    if (shown == null) {
      _failSource();
      return;
    }
    if ((shown - target).abs() > maxFrameDrift) {
      _emitFrame(SeekPreviewFrame.unavailable);
      return;
    }
    _shownSecond = second;
    _emitFrame(SeekPreviewFrame.ready);
  }

  Future<Duration?> _requestFrame(VideoSource source, Duration target) async {
    if (!_isOpen) {
      _isOpen = true;
      _engine.open(source);
    }
    _answerTimer ??= Timer(frameTimeout, _failSource);
    _frameWaitTimer?.cancel();
    _frameWaitTimer = Timer(maxFrameWait, _failSource);
    final shown = await _engine.showFrame(target);
    if (shown != null) {
      _stopAnswerTimer();
      _frameWaitTimer?.cancel();
    }
    return shown;
  }

  bool _isCurrent(int generation) => !isClosed && generation == _generation;

  void _onProgress() {
    if (_answerTimer == null) return;
    _stopAnswerTimer();
    _answerTimer = Timer(frameTimeout, _failSource);
  }

  void _failSource() {
    _cancelRequest();
    _releaseEngine();
    _hasFailed = true;
    _emitFrame(SeekPreviewFrame.unavailable);
  }

  void _stopAnswerTimer() {
    _answerTimer?.cancel();
    _answerTimer = null;
  }

  void _emitFrame(SeekPreviewFrame frame) =>
      emit(SeekPreviewState(position: state.position, frame: frame));

  void _cancelRequest() {
    _requestTimer?.cancel();
    _frameWaitTimer?.cancel();
    _generation++;
  }

  void _releaseEngine() {
    _stopAnswerTimer();
    if (!_isOpen) return;
    _isOpen = false;
    _engine.release();
  }

  @override
  Future<void> close() async {
    _cancelRequest();
    _stopAnswerTimer();
    await _progressSubscription.cancel();
    await _engine.dispose();
    await super.close();
  }
}
