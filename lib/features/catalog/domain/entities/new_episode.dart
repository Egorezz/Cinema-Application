import 'package:equatable/equatable.dart';

class NewEpisode extends Equatable {
  const NewEpisode({
    required this.episodeId,
    required this.titleId,
    required this.title,
    required this.seasonNumber,
    required this.episodeNumber,
    this.posterPath,
  });

  final int episodeId;
  final int titleId;
  final String title;
  final String? posterPath;
  final int seasonNumber;
  final int episodeNumber;

  @override
  List<Object?> get props => [
    episodeId,
    titleId,
    title,
    posterPath,
    seasonNumber,
    episodeNumber,
  ];
}
