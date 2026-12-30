import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';

class TitleDetailsMapper {
  const TitleDetailsMapper();

  TitleDetails fromRow(Map<String, dynamic> row) {
    final title = _string(row['title']).trim();
    return TitleDetails(
      id: _int(row['id']),
      type: _type(row['type']),
      title: title,
      originalTitle: _originalTitle(row['original_title'], title),
      overview: _trimmedOrNull(row['overview']),
      posterPath: _stringOrNull(row['poster_path']),
      backdropPath: _stringOrNull(row['backdrop_path']),
      year: _intOrNull(row['year']),
      rating: _rating(row['rating']),
      genres: _genres(row['genres']),
      seasonNumbers: _seasons(row['seasons']),
      isEnded: const {'ended', 'canceled'}.contains(row['status']),
    );
  }

  String? _originalTitle(Object? value, String title) {
    final original = _trimmedOrNull(value);
    return original == title ? null : original;
  }

  String? _trimmedOrNull(Object? value) {
    final text = _stringOrNull(value)?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  double? _rating(Object? value) {
    final rating = _doubleOrNull(value);
    return rating == null || rating <= 0 ? null : rating;
  }

  List<String> _genres(Object? value) {
    if (value == null) return const [];
    if (value is! List) {
      throw FormatException('genres is not a list: $value');
    }
    return [for (final genre in value) _genreName(genre)]
      ..sort((a, b) => a.compareTo(b));
  }

  String _genreName(Object? genre) => genre is Map
      ? _string(genre['name'])
      : throw FormatException('genre is not an object: $genre');

  List<int> _seasons(Object? value) {
    if (value == null) return const [];
    if (value is! List) {
      throw FormatException('seasons is not a list: $value');
    }
    final numbers = [for (final season in value) _seasonNumber(season)];
    final regular = numbers.where((n) => n != 0).toList()..sort();
    return [...regular, if (numbers.contains(0)) 0];
  }

  int _seasonNumber(Object? season) => season is Map
      ? _int(season['season_number'])
      : throw FormatException('season is not an object: $season');

  TitleType _type(Object? value) => switch (value) {
    'movie' => TitleType.movie,
    'series' => TitleType.series,
    _ => throw FormatException('unknown title type: $value'),
  };

  String _string(Object? value) => value is String
      ? value
      : throw FormatException('expected a string, got: $value');

  String? _stringOrNull(Object? value) => value == null ? null : _string(value);

  int _int(Object? value) => value is num
      ? value.toInt()
      : throw FormatException('expected a number, got: $value');

  int? _intOrNull(Object? value) => value == null ? null : _int(value);

  double? _doubleOrNull(Object? value) => switch (value) {
    null => null,
    num() => value.toDouble(),
    _ => throw FormatException('expected a number, got: $value'),
  };
}
