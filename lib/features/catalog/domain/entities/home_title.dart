import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:equatable/equatable.dart';

class HomeTitle extends Equatable {
  const HomeTitle({
    required this.id,
    required this.type,
    required this.title,
    this.posterPath,
    this.year,
  });

  final int id;
  final TitleType type;
  final String title;
  final String? posterPath;
  final int? year;

  @override
  List<Object?> get props => [id, type, title, posterPath, year];
}
