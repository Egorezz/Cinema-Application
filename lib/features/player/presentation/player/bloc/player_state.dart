import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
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
    this.navigation = EpisodeNavigation.none,
    this.resumeOffer,
    this.source,
  });

  final PlayerViewStatus status;
  final PlaybackSnapshot playback;
  final bool isFullscreen;
  final EpisodeNavigation navigation;
  final Duration? resumeOffer;
  final VideoSource? source;

  PlayerState copyWith({
    PlayerViewStatus? status,
    PlaybackSnapshot? playback,
    bool? isFullscreen,
    EpisodeNavigation? navigation,
    Duration? resumeOffer,
    bool clearResumeOffer = false,
    VideoSource? source,
    bool clearSource = false,
  }) => PlayerState(
    status: status ?? this.status,
    playback: playback ?? this.playback,
    isFullscreen: isFullscreen ?? this.isFullscreen,
    navigation: navigation ?? this.navigation,
    resumeOffer: clearResumeOffer ? null : resumeOffer ?? this.resumeOffer,
    source: clearSource ? null : source ?? this.source,
  );

  @override
  List<Object?> get props => [
    status,
    playback,
    isFullscreen,
    navigation,
    resumeOffer,
    source,
  ];
}
