import 'package:equatable/equatable.dart';

sealed class PlayerTarget extends Equatable {
  const PlayerTarget();
}

final class EpisodeTarget extends PlayerTarget {
  const EpisodeTarget(this.episodeId);

  final int episodeId;

  @override
  List<Object?> get props => [episodeId];
}

final class MovieTarget extends PlayerTarget {
  const MovieTarget(this.titleId);

  final int titleId;

  @override
  List<Object?> get props => [titleId];
}
