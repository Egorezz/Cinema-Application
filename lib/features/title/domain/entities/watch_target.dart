import 'package:equatable/equatable.dart';

sealed class WatchTarget extends Equatable {
  const WatchTarget({required this.isContinuation});

  final bool isContinuation;
}

final class EpisodeWatchTarget extends WatchTarget {
  const EpisodeWatchTarget({
    required this.episodeId,
    required this.seasonNumber,
    required this.episodeNumber,
    required this.isAired,
    required super.isContinuation,
    this.airDate,
    this.airsInCurrentYear = true,
  });

  final int episodeId;
  final int seasonNumber;
  final int episodeNumber;
  final bool isAired;
  final DateTime? airDate;
  final bool airsInCurrentYear;

  @override
  List<Object?> get props => [
    episodeId,
    seasonNumber,
    episodeNumber,
    isAired,
    isContinuation,
    airDate,
    airsInCurrentYear,
  ];
}

final class MovieWatchTarget extends WatchTarget {
  const MovieWatchTarget({
    required this.titleId,
    required super.isContinuation,
  });

  final int titleId;

  @override
  List<Object?> get props => [titleId, isContinuation];
}
