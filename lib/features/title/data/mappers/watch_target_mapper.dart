import 'package:cinema_app/core/utils/clock.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';

class WatchTargetMapper {
  const WatchTargetMapper({required this._clock});

  final Clock _clock;

  EpisodeWatchTarget episodeFromRow(Map<String, dynamic> row) {
    final airDate = _dateOrNull(row['air_date']);
    final today = _todayUtc();
    return EpisodeWatchTarget(
      episodeId: _int(row['episode_id']),
      seasonNumber: _int(row['season_number']),
      episodeNumber: _int(row['episode_number']),
      isAired: airDate != null && !airDate.isAfter(today),
      isContinuation: _bool(row['is_continuation']),
      airDate: airDate,
      airsInCurrentYear: airDate == null || airDate.year == today.year,
    );
  }

  MovieWatchTarget movieFromRow(int titleId, Map<String, dynamic>? row) {
    if (row == null) {
      return MovieWatchTarget(titleId: titleId, isContinuation: false);
    }
    final position = _int(row['position_sec']);
    final isFinished = _bool(row['is_finished']);
    return MovieWatchTarget(
      titleId: titleId,
      isContinuation: !isFinished && position > 0,
    );
  }

  DateTime _todayUtc() {
    final now = _clock.now().toUtc();
    return DateTime.utc(now.year, now.month, now.day);
  }

  DateTime? _dateOrNull(Object? value) {
    if (value == null) return null;
    if (value is! String) {
      throw FormatException('expected a YYYY-MM-DD date, got: $value');
    }
    final parts = value.split('-');
    if (parts.length != 3) {
      throw FormatException('expected a YYYY-MM-DD date, got: $value');
    }
    final [year, month, day] = [
      for (final part in parts)
        int.tryParse(part) ??
            (throw FormatException('expected a YYYY-MM-DD date, got: $value')),
    ];
    return DateTime.utc(year, month, day);
  }

  int _int(Object? value) => value is num
      ? value.toInt()
      : throw FormatException('expected a number, got: $value');

  bool _bool(Object? value) => value is bool
      ? value
      : throw FormatException('expected a bool, got: $value');
}
