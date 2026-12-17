import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:equatable/equatable.dart';

sealed class PlayerViewStatus extends Equatable {
  const PlayerViewStatus();

  @override
  List<Object?> get props => const [];
}

final class PlayerLoading extends PlayerViewStatus {
  const PlayerLoading();
}

final class PlayerReady extends PlayerViewStatus {
  const PlayerReady();
}

final class PlayerNoSources extends PlayerViewStatus {
  const PlayerNoSources();
}

final class PlayerFailed extends PlayerViewStatus {
  const PlayerFailed(this.failure);

  final PlayerFailure failure;

  @override
  List<Object?> get props => [failure];
}

class PlayerState extends Equatable {
  const PlayerState({
    this.status = const PlayerLoading(),
    this.playback = const PlaybackSnapshot(),
    this.isFullscreen = false,
  });

  final PlayerViewStatus status;
  final PlaybackSnapshot playback;
  final bool isFullscreen;

  PlayerState copyWith({
    PlayerViewStatus? status,
    PlaybackSnapshot? playback,
    bool? isFullscreen,
  }) => PlayerState(
    status: status ?? this.status,
    playback: playback ?? this.playback,
    isFullscreen: isFullscreen ?? this.isFullscreen,
  );

  @override
  List<Object?> get props => [status, playback, isFullscreen];
}
