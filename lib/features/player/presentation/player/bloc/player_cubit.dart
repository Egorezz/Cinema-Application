import 'dart:async';
import 'dart:developer';

import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/watch_progress.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/domain/services/fullscreen_service.dart';
import 'package:cinema_app/features/player/domain/services/playback_engine.dart';
import 'package:cinema_app/features/player/domain/usecases/get_episode_navigation.dart';
import 'package:cinema_app/features/player/domain/usecases/get_video_sources.dart';
import 'package:cinema_app/features/player/domain/usecases/get_watch_progress.dart';
import 'package:cinema_app/features/player/domain/usecases/save_watch_progress.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PlayerCubit extends Cubit<PlayerState> {
  PlayerCubit({
    required this._target,
    required this._getVideoSources,
    required this._getEpisodeNavigation,
    required this._getWatchProgress,
    required this._saveWatchProgress,
    required this._engine,
    required this._fullscreen,
  }) : super(PlayerState(isFullscreen: _fullscreen.isFullscreen)) {
    _subscriptions = [
      _engine.snapshots.listen(_onSnapshot),
      _engine.failures.listen(
        (failure) => _emit(state.copyWith(status: PlayerFailed(failure))),
      ),
      _fullscreen.changes.listen(
        (isFullscreen) => _emit(state.copyWith(isFullscreen: isFullscreen)),
      ),
    ];
    _ticker = Timer.periodic(saveInterval, (_) => _onTick());
  }

  static const seekStep = Duration(seconds: 10);
  static const saveInterval = Duration(seconds: 15);
  static const resumeOfferTimeout = Duration(seconds: 30);

  PlayerTarget _target;
  final GetVideoSources _getVideoSources;
  final GetEpisodeNavigation _getEpisodeNavigation;
  final GetWatchProgress _getWatchProgress;
  final SaveWatchProgress _saveWatchProgress;
  final PlaybackEngine _engine;
  final FullscreenService _fullscreen;
  late final List<StreamSubscription<Object>> _subscriptions;
  late final Timer _ticker;
  int _loadGeneration = 0;
  Future<void> _pendingSave = Future<void>.value();
  Duration _lastPosition = Duration.zero;
  bool _finishAttempted = false;
  bool _finishSent = false;
  bool _loadedFinished = false;
  bool _tracksTarget = false;
  Duration? _requestedStart;
  Duration? _pendingStart;
  bool _durationReset = false;

  PlayerTarget get target => _target;

  String get viewType => _engine.viewType;

  Object get viewParams => _engine.viewParams;

  bool get canControlVolume => _engine.canControlVolume;

  bool get canToggleFullscreen =>
      _engine.canEnterNativeFullscreen || _fullscreen.isSupported;

  Future<void> open(PlayerTarget target, {Duration? startAt}) async {
    if (target == _target) return;
    _queueSave();
    _tracksTarget = false;
    _target = target;
    _lastPosition = Duration.zero;
    _requestedStart = null;
    _finishAttempted = false;
    _finishSent = false;
    _loadedFinished = false;
    await load(startAt: startAt);
  }

  Future<void> load({Duration? startAt}) async {
    final hasFailed = state.status is PlayerFailed;
    final isRetry = hasFailed && _lastPosition > Duration.zero;
    final start = isRetry
        ? _lastPosition
        : startAt ?? (hasFailed ? _requestedStart : null);
    final hasStart = start != null && start > Duration.zero;
    _requestedStart = hasStart ? start : null;
    _pendingStart = hasStart ? start : null;
    _durationReset = state.playback.duration == Duration.zero;
    final generation = ++_loadGeneration;
    final target = _target;
    final keepsPlaybackView = state.status is PlayerReady;
    _tracksTarget = false;
    _emit(
      state.copyWith(
        status: keepsPlaybackView ? state.status : const PlayerLoading(),
        navigation: EpisodeNavigation.none,
        clearResumeOffer: true,
      ),
    );
    if (target case EpisodeTarget(:final episodeId)) {
      unawaited(_loadNavigation(episodeId, generation));
    }
    final progress = hasStart
        ? Future<WatchProgress?>.value()
        : _loadProgress(target);
    try {
      final sources = await _getVideoSources(target);
      if (_isStale(generation)) return;
      if (sources.isEmpty) {
        _pendingStart = null;
        _engine.pause();
        _emit(state.copyWith(status: const PlayerNoSources()));
        return;
      }
      final saved = await progress;
      if (_isStale(generation)) return;
      if (!isRetry) _loadedFinished = saved?.isFinished ?? false;
      await _engine.load(sources.first);
      if (_isStale(generation) || state.status is PlayerFailed) return;
      _tracksTarget = true;
      _emit(
        state.copyWith(
          status: const PlayerReady(),
          resumeOffer: _resumeOfferFrom(saved),
        ),
      );
      await _engine.play();
    } on PlayerFailure catch (failure) {
      if (_isStale(generation)) return;
      _pendingStart = null;
      _engine.pause();
      _emit(state.copyWith(status: PlayerFailed(failure)));
    } on Object catch (error, stackTrace) {
      log(
        'player load failed',
        name: 'player',
        error: error,
        stackTrace: stackTrace,
      );
      if (_isStale(generation)) return;
      _pendingStart = null;
      _engine.pause();
      _emit(state.copyWith(status: const PlayerFailed(PlayerUnknownFailure())));
    }
  }

  Future<void> saveProgress() {
    _queueSave();
    return _pendingSave;
  }

  void acceptResume() {
    final offer = state.resumeOffer;
    if (offer == null) return;
    _emit(state.copyWith(clearResumeOffer: true));
    if (state.playback.duration > Duration.zero) {
      _engine.seek(offer);
      return;
    }
    _pendingStart = offer;
    _durationReset = true;
  }

  void dismissResume() => _emit(state.copyWith(clearResumeOffer: true));

  bool _isStale(int generation) => isClosed || generation != _loadGeneration;

  void _applyPendingStart(Duration duration) {
    if (duration == Duration.zero) {
      _durationReset = true;
      return;
    }
    final start = _pendingStart;
    if (start == null || !_durationReset) return;
    _pendingStart = null;
    if (start < duration) _engine.seek(start);
  }

  Future<WatchProgress?> _loadProgress(PlayerTarget target) async {
    try {
      return await _getWatchProgress(target);
    } on Object catch (error, stackTrace) {
      log(
        'watch progress load failed',
        name: 'player',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Duration? _resumeOfferFrom(WatchProgress? progress) {
    if (progress == null || progress.isFinished) return null;
    if (progress.position.inSeconds <= 0) return null;
    if (progress.position >= progress.duration) return null;
    return progress.position;
  }

  Future<void> _loadNavigation(int episodeId, int generation) async {
    try {
      final navigation = await _getEpisodeNavigation(episodeId);
      if (_isStale(generation)) return;
      _emit(state.copyWith(navigation: navigation));
    } on Object catch (error, stackTrace) {
      log(
        'episode navigation failed',
        name: 'player',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void _onSnapshot(PlaybackSnapshot snapshot) {
    final wasPlaying = state.playback.isPlaying;
    if (_tracksTarget && snapshot.position > Duration.zero) {
      _lastPosition = snapshot.position;
    }
    final offerExpired =
        state.resumeOffer != null && snapshot.position >= resumeOfferTimeout;
    _emit(state.copyWith(playback: snapshot, clearResumeOffer: offerExpired));
    _applyPendingStart(snapshot.duration);
    if (wasPlaying && !snapshot.isPlaying) {
      _queueSave();
      return;
    }
    if (!_finishAttempted && _shouldMarkFinished()) _queueSave();
  }

  void _onTick() {
    if (state.playback.isPlaying) _queueSave();
  }

  bool _shouldMarkFinished() {
    if (_finishSent || _loadedFinished || state.resumeOffer != null) {
      return false;
    }
    final positionSec = state.playback.position.inSeconds;
    final durationSec = state.playback.duration.inSeconds;
    return durationSec > 0 &&
        positionSec > 0 &&
        positionSec * 10 >= durationSec * 9;
  }

  void _queueSave() {
    final positionSec = state.playback.position.inSeconds;
    final durationSec = state.playback.duration.inSeconds;
    if (!_tracksTarget || durationSec <= 0 || positionSec <= 0) return;
    if (state.resumeOffer != null) return;
    final markFinished = _shouldMarkFinished();
    if (markFinished) {
      _finishAttempted = true;
      _finishSent = true;
    }
    final target = _target;
    _pendingSave = _pendingSave.then(
      (_) => _sendProgress(
        target,
        positionSec: positionSec,
        durationSec: durationSec,
        markFinished: markFinished,
      ),
    );
  }

  Future<void> _sendProgress(
    PlayerTarget target, {
    required int positionSec,
    required int durationSec,
    required bool markFinished,
  }) async {
    try {
      await _saveWatchProgress(
        target,
        positionSec: positionSec,
        durationSec: durationSec,
        markFinished: markFinished,
      );
    } on Object catch (error, stackTrace) {
      if (markFinished && target == _target) _finishSent = false;
      log(
        'watch progress save failed',
        name: 'player',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> togglePlay() async {
    if (state.playback.isPlaying) {
      _engine.pause();
      return;
    }
    await _engine.play();
  }

  void seek(Duration position) {
    final duration = state.playback.duration;
    if (duration <= Duration.zero) return;
    final clamped = position < Duration.zero
        ? Duration.zero
        : (position > duration ? duration : position);
    _emit(state.copyWith(clearResumeOffer: true));
    _engine.seek(clamped);
  }

  void seekBackward() => seek(state.playback.position - seekStep);

  void seekForward() => seek(state.playback.position + seekStep);

  void setVolume(double volume) {
    final clamped = volume.clamp(0, 1).toDouble();
    _engine.setVolume(clamped);
    if (clamped > 0 && state.playback.isMuted) _engine.setMuted(muted: false);
  }

  void toggleMute() => _engine.setMuted(muted: !state.playback.isMuted);

  Future<void> toggleFullscreen() async {
    if (_engine.canEnterNativeFullscreen) {
      _engine.enterNativeFullscreen();
      return;
    }
    if (_fullscreen.isFullscreen) {
      await _fullscreen.exit();
      return;
    }
    await _fullscreen.enter();
  }

  void _emit(PlayerState next) {
    if (isClosed) return;
    emit(next);
  }

  @override
  Future<void> close() async {
    _ticker.cancel();
    _loadGeneration++;
    _queueSave();
    if (_fullscreen.isFullscreen) await _fullscreen.exit();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _engine.dispose();
    await _fullscreen.dispose();
    await _pendingSave;
    await super.close();
  }
}
