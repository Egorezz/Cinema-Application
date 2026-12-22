import 'package:cinema_app/core/utils/clock.dart';
import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/entities/episode_progress.dart';

class EpisodeMapper {
  const EpisodeMapper({required this._clock});

  final Clock _clock;

  Episode fromRow(Map<String, dynamic> row) {
    final season = _map(row['seasons'], 'seasons');
    final title = _mapOrNull(season['titles'], 'titles');
    final airDate = _dateOrNull(row['air_date']);
    final today = _todayUtc();
    return Episode(
      id: _int(row['id']),
      seasonNumber: _int(season['season_number']),
      episodeNumber: _int(row['episode_number']),
      isAired: airDate != null && !airDate.isAfter(today),
      name: _trimmedOrNull(row['name']),
      imagePath:
          _stringOrNull(row['still_path']) ??
          _stringOrNull(title?['backdrop_path']),
      runtimeMinutes: _intOrNull(row['runtime']),
      airDate: airDate,
      progress: _progress(row['watch_progress']),
      airsInCurrentYear: airDate == null || airDate.year == today.year,
    );
  }

  ({int titleId, int seasonNumber}) seasonFromRow(Map<String, dynamic> row) {
    final season = _map(row['seasons'], 'seasons');
    return (
      titleId: _int(season['title_id']),
      seasonNumber: _int(season['season_number']),
    );
  }

  DateTime _todayUtc() {
    final now = _clock.now().toUtc();
    return DateTime.utc(now.year, now.month, now.day);
  }

  EpisodeProgress? _progress(Object? value) {
    if (value == null) return null;
    if (value is! List) {
      throw FormatException('watch_progress is not a list: $value');
    }
    if (value.isEmpty) return null;
    final row = _map(value.first, 'watch_progress');
    final duration = _int(row['duration_sec']);
    if (duration <= 0) return null;
    return EpisodeProgress(
      positionSec: _int(row['position_sec']),
      durationSec: duration,
      isFinished: _bool(row['is_finished']),
    );
  }

  DateTime? _dateOrNull(Object? value) {
    final text = _stringOrNull(value);
    if (text == null) return null;
    final parts = text.split('-');
    if (parts.length != 3) {
      throw FormatException('expected a YYYY-MM-DD date, got: $text');
    }
    final [year, month, day] = [
      for (final part in parts)
        int.tryParse(part) ??
            (throw FormatException('expected a YYYY-MM-DD date, got: $text')),
    ];
    return DateTime.utc(year, month, day);
  }

  Map<String, dynamic> _map(Object? value, String name) =>
      value is Map<String, dynamic>
      ? value
      : throw FormatException('$name is not an object: $value');

  Map<String, dynamic>? _mapOrNull(Object? value, String name) =>
      value == null ? null : _map(value, name);

  String? _trimmedOrNull(Object? value) {
    final text = _stringOrNull(value)?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  String _string(Object? value) => value is String
      ? value
      : throw FormatException('expected a string, got: $value');

  String? _stringOrNull(Object? value) => value == null ? null : _string(value);

  int _int(Object? value) => value is num
      ? value.toInt()
      : throw FormatException('expected a number, got: $value');

  int? _intOrNull(Object? value) => value == null ? null : _int(value);

  bool _bool(Object? value) => value is bool
      ? value
      : throw FormatException('expected a bool, got: $value');
}
