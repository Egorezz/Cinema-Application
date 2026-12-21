import 'package:cinema_app/features/title/domain/entities/episode_progress.dart';
import 'package:equatable/equatable.dart';

class Episode extends Equatable {
  const Episode({
    required this.id,
    required this.seasonNumber,
    required this.episodeNumber,
    required this.isAired,
    this.name,
    this.imagePath,
    this.runtimeMinutes,
    this.airDate,
    this.progress,
    this.airsInCurrentYear = true,
  });

  final int id;
  final int seasonNumber;
  final int episodeNumber;
  final bool isAired;
  final String? name;
  final String? imagePath;
  final int? runtimeMinutes;
  final DateTime? airDate;
  final EpisodeProgress? progress;
  final bool airsInCurrentYear;

  @override
  List<Object?> get props => [
    id,
    seasonNumber,
    episodeNumber,
    isAired,
    name,
    imagePath,
    runtimeMinutes,
    airDate,
    progress,
    airsInCurrentYear,
  ];
}
