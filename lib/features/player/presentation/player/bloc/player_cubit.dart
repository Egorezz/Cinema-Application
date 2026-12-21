import 'dart:async';
import 'dart:developer';

import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/domain/services/fullscreen_service.dart';
import 'package:cinema_app/features/player/domain/services/playback_engine.dart';
import 'package:cinema_app/features/player/domain/usecases/get_episode_navigation.dart';
import 'package:cinema_app/features/player/domain/usecases/get_video_sources.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PlayerCubit extends Cubit<PlayerState> {
  PlayerCubit({
    required this._target,
    required this._getVideoSources,
    required this._getEpisodeNavigation,
    required this._engine,
    required this._fullscreen,
  }) : super(PlayerState(isFullscreen: _fullscreen.isFullscreen)) {
    _subscriptions = [
      _engine.snapshots.listen((snapshot) {
        _emit(state.copyWith(playback: snapshot));
        _applyPendingStart(snapshot.duration);
      }),
      _engine.failures.listen(
        (failure) => _emit(state.copyWith(status: PlayerFailed(failure))),
      ),
      _fullscreen.changes.listen(
        (isFullscreen) => _emit(state.copyWith(isFullscreen: isFullscreen)),
      ),
    ];
  }

  static const seekStep = Duration(seconds: 10);

  PlayerTarget _target;
  final GetVideoSources _getVideoSources;
  final GetEpisodeNavigation _getEpisodeNavigation;
  final PlaybackEngine _engine;
  final FullscreenService _fullscreen;
  late final List<StreamSubscription<Object>> _subscriptions;
  int _loadGeneration = 0;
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
    _target = target;
    await load(startAt: startAt);
  }

  Future<void> load({Duration? startAt}) async {
    _pendingStart = startAt != null && startAt > Duration.zero ? startAt : null;
    _durationReset = state.playback.duration == Duration.zero;
    final generation = ++_loadGeneration;
    final target = _target;
    final keepsPlaybackView = state.status is PlayerReady;
    _emit(
      state.copyWith(
        status: keepsPlaybackView ? state.status : const PlayerLoading(),
        navigation: EpisodeNavigation.none,
      ),
    );
    if (target case EpisodeTarget(:final episodeId)) {
      unawaited(_loadNavigation(episodeId, generation));
    }
    try {
      final sources = await _getVideoSources(target);
      if (_isStale(generation)) return;
      if (sources.isEmpty) {
        _pendingStart = null;
        _emit(state.copyWith(status: const PlayerNoSources()));
        return;
      }
      await _engine.load(sources.first);
      if (_isStale(generation) || state.status is PlayerFailed) return;
      _emit(state.copyWith(status: const PlayerReady()));
      await _engine.play();
    } on PlayerFailure catch (failure) {
      if (_isStale(generation)) return;
      _pendingStart = null;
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
      _emit(state.copyWith(status: const PlayerFailed(PlayerUnknownFailure())));
    }
  }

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
    if (_fullscreen.isFullscreen) await _fullscreen.exit();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _engine.dispose();
    await _fullscreen.dispose();
    await super.close();
  }
}
