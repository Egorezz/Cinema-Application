import 'dart:async';
import 'dart:developer';

import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/watch_progress.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/domain/services/fullscreen_service.dart';
import 'package:cinema_app/features/player/domain/services/playback_engine.dart';
import 'package:cinema_app/features/player/domain/services/playback_start_position.dart';
import 'package:cinema_app/features/player/domain/services/watch_progress_tracker.dart';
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
    required SaveWatchProgress saveWatchProgress,
    required this._engine,
    required this._fullscreen,
  }) : _progress = WatchProgressTracker(
         target: _target,
         save: saveWatchProgress,
       ),
       super(PlayerState(isFullscreen: _fullscreen.isFullscreen)) {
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
  final WatchProgressTracker _progress;
  final PlaybackStartPosition _start = PlaybackStartPosition();
  final PlaybackEngine _engine;
  final FullscreenService _fullscreen;
  late final List<StreamSubscription<Object>> _subscriptions;
  late final Timer _ticker;
  int _loadGeneration = 0;

  PlayerTarget get target => _target;

  String get viewType => _engine.viewType;

  Object get viewParams => _engine.viewParams;

  bool get canControlVolume => _engine.canControlVolume;

  bool get canToggleFullscreen =>
      _engine.canEnterNativeFullscreen || _fullscreen.isSupported;

  Future<void> open(PlayerTarget target, {Duration? startAt}) async {
    if (target == _target) return;
    _queueSave();
    _target = target;
    _progress.switchTo(target);
    _start.clear();
    await load(startAt: startAt);
  }

  Future<void> load({Duration? startAt}) async {
    final hasFailed = state.status is PlayerFailed;
    final isRetry = hasFailed && _progress.lastPosition > Duration.zero;
    _start.request(
      isRetry
          ? _progress.lastPosition
          : startAt ?? (hasFailed ? _start.requested : null),
      currentDuration: state.playback.duration,
    );
    final generation = ++_loadGeneration;
    final target = _target;
    final keepsPlaybackView = state.status is PlayerReady;
    _progress.detach();
    _emit(
      state.copyWith(
        status: keepsPlaybackView ? state.status : const PlayerLoading(),
        navigation: EpisodeNavigation.none,
        clearResumeOffer: true,
        clearSource: true,
      ),
    );
    if (target case EpisodeTarget(:final episodeId)) {
      unawaited(_loadNavigation(episodeId, generation));
    }
    final progress = _start.requested != null
        ? Future<WatchProgress?>.value()
        : _loadProgress(target);
    try {
      final sources = await _getVideoSources(target);
      if (_isStale(generation)) return;
      if (sources.isEmpty) {
        _start.cancelPending();
        _engine.pause();
        _emit(state.copyWith(status: const PlayerNoSources()));
        return;
      }
      final saved = await progress;
      if (_isStale(generation)) return;
      await _engine.load(sources.first);
      if (_isStale(generation) || state.status is PlayerFailed) return;
      _progress.attach(
        wasFinished: isRetry ? null : saved?.isFinished ?? false,
      );
      _emit(
        state.copyWith(
          status: const PlayerReady(),
          resumeOffer: _resumeOfferFrom(saved),
          source: sources.first,
        ),
      );
      await _engine.play();
    } on PlayerFailure catch (failure) {
      if (_isStale(generation)) return;
      _start.cancelPending();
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
      _start.cancelPending();
      _engine.pause();
      _emit(state.copyWith(status: const PlayerFailed(PlayerUnknownFailure())));
    }
  }

  Future<void> saveProgress() {
    _queueSave();
    return _progress.pendingSave;
  }

  void acceptResume() {
    final offer = state.resumeOffer;
    if (offer == null) return;
    _emit(state.copyWith(clearResumeOffer: true));
    if (state.playback.duration > Duration.zero) {
      _engine.seek(offer);
      return;
    }
    _start.deferUntilDuration(offer);
  }

  void dismissResume() => _emit(state.copyWith(clearResumeOffer: true));

  bool _isStale(int generation) => isClosed || generation != _loadGeneration;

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
    _progress.track(snapshot);
    final offerExpired =
        state.resumeOffer != null && snapshot.position >= resumeOfferTimeout;
    _emit(state.copyWith(playback: snapshot, clearResumeOffer: offerExpired));
    final start = _start.takeFor(snapshot.duration);
    if (start != null) _engine.seek(start);
    final hasPaused = wasPlaying && !snapshot.isPlaying;
    if (hasPaused || _progress.crossesFinish(snapshot)) _queueSave();
  }

  void _onTick() {
    if (state.playback.isPlaying) _queueSave();
  }

  void _queueSave() {
    if (state.resumeOffer != null) return;
    _progress.save(state.playback);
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
    await _progress.pendingSave;
    await super.close();
  }
}
