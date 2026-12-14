import 'package:cinema_app/features/catalog/domain/entities/catalog_genre.dart';
import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/new_episode.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';

class HomeRowMapper {
  const HomeRowMapper();

  List<ContinueWatchingItem> continueWatching(List<dynamic> rows) => [
    for (final row in _rows(rows)) ?_continueItem(row),
  ];

  List<NewEpisode> newEpisodes(List<dynamic> rows) => [
    for (final row in _rows(rows))
      NewEpisode(
        episodeId: _int(row['episode_id']),
        titleId: _int(row['title_id']),
        title: _string(row['title']),
        posterPath: _stringOrNull(row['poster_path']),
        seasonNumber: _int(row['season_number']),
        episodeNumber: _int(row['episode_number']),
      ),
  ];

  List<HomeTitle> popularTitles(List<dynamic> rows) => [
    for (final row in _rows(rows))
      HomeTitle(
        id: _int(row['id']),
        type: _type(row['type']),
        title: _string(row['title']),
        posterPath: _stringOrNull(row['poster_path']),
        year: _intOrNull(row['year']),
      ),
  ];

  List<CatalogGenre> genres(List<dynamic> rows) => [
    for (final row in _rows(rows))
      CatalogGenre(id: _int(row['id']), name: _string(row['name'])),
  ];

  ContinueWatchingItem? _continueItem(Map<String, dynamic> row) {
    final type = _type(row['title_type']);
    final episodeId = _intOrNull(row['episode_id']);
    if (type == TitleType.series && episodeId == null) return null;
    return ContinueWatchingItem(
      titleId: _int(row['title_id']),
      type: type,
      title: _string(row['title']),
      posterPath: _stringOrNull(row['poster_path']),
      episodeId: episodeId,
      seasonNumber: _intOrNull(row['season_number']),
      episodeNumber: _intOrNull(row['episode_number']),
      positionSec: _int(row['position_sec']),
    );
  }

  TitleType _type(Object? value) => switch (value) {
    'movie' => TitleType.movie,
    'series' => TitleType.series,
    _ => throw FormatException('unknown title type: $value'),
  };

  Iterable<Map<String, dynamic>> _rows(List<dynamic> rows) => rows.map(
    (row) => row is Map<String, dynamic>
        ? row
        : throw FormatException('row is not an object: $row'),
  );

  String _string(Object? value) => value is String
      ? value
      : throw FormatException('expected a string, got: $value');

  String? _stringOrNull(Object? value) => value == null ? null : _string(value);

  int _int(Object? value) => value is num
      ? value.toInt()
      : throw FormatException('expected a number, got: $value');

  int? _intOrNull(Object? value) => value == null ? null : _int(value);
}
