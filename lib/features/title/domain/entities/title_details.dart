import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:equatable/equatable.dart';

class TitleDetails extends Equatable {
  const TitleDetails({
    required this.id,
    required this.type,
    required this.title,
    this.originalTitle,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.year,
    this.rating,
    this.genres = const [],
    this.seasonNumbers = const [],
    this.isEnded = false,
  });

  final int id;
  final TitleType type;
  final String title;
  final String? originalTitle;
  final String? overview;
  final String? posterPath;
  final String? backdropPath;
  final int? year;
  final double? rating;
  final List<String> genres;
  final List<int> seasonNumbers;
  final bool isEnded;

  @override
  List<Object?> get props => [
    id,
    type,
    title,
    originalTitle,
    overview,
    posterPath,
    backdropPath,
    year,
    rating,
    genres,
    seasonNumbers,
    isEnded,
  ];
}
