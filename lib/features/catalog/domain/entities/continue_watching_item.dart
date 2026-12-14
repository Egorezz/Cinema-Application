import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:equatable/equatable.dart';

class ContinueWatchingItem extends Equatable {
  const ContinueWatchingItem({
    required this.titleId,
    required this.type,
    required this.title,
    required this.positionSec,
    this.posterPath,
    this.episodeId,
    this.seasonNumber,
    this.episodeNumber,
  });

  final int titleId;
  final TitleType type;
  final String title;
  final String? posterPath;
  final int? episodeId;
  final int? seasonNumber;
  final int? episodeNumber;
  final int positionSec;

  @override
  List<Object?> get props => [
    titleId,
    type,
    title,
    posterPath,
    episodeId,
    seasonNumber,
    episodeNumber,
    positionSec,
  ];
}
