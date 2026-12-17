import 'dart:async';
import 'dart:developer';

import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/domain/services/playback_engine.dart';
import 'package:cinema_app/features/player/domain/usecases/get_video_sources.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PlayerCubit extends Cubit<PlayerState> {
  PlayerCubit({
    required this._target,
    required this._getVideoSources,
    required this._engine,
  }) : super(const PlayerState()) {
    _subscriptions = [
      _engine.snapshots.listen(
        (snapshot) => _emit(state.copyWith(playback: snapshot)),
      ),
      _engine.failures.listen(
        (failure) => _emit(state.copyWith(status: PlayerFailed(failure))),
      ),
    ];
  }

  static const seekStep = Duration(seconds: 10);

  final PlayerTarget _target;
  final GetVideoSources _getVideoSources;
  final PlaybackEngine _engine;
  late final List<StreamSubscription<Object>> _subscriptions;

  String get viewType => _engine.viewType;

  Object get viewParams => _engine.viewParams;

  bool get canControlVolume => _engine.canControlVolume;

  bool get canEnterNativeFullscreen => _engine.canEnterNativeFullscreen;

  Future<void> load() async {
    _emit(state.copyWith(status: const PlayerLoading()));
    try {
      final sources = await _getVideoSources(_target);
      if (isClosed) return;
      if (sources.isEmpty) {
        _emit(state.copyWith(status: const PlayerNoSources()));
        return;
      }
      await _engine.load(sources.first);
      if (isClosed || state.status is PlayerFailed) return;
      _emit(state.copyWith(status: const PlayerReady()));
      await _engine.play();
    } on PlayerFailure catch (failure) {
      _emit(state.copyWith(status: PlayerFailed(failure)));
    } on Object catch (error, stackTrace) {
      log(
        'player load failed',
        name: 'player',
        error: error,
        stackTrace: stackTrace,
      );
      _emit(state.copyWith(status: const PlayerFailed(PlayerUnknownFailure())));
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

  void enterNativeFullscreen() => _engine.enterNativeFullscreen();

  void _emit(PlayerState next) {
    if (isClosed) return;
    emit(next);
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _engine.dispose();
    await super.close();
  }
}
