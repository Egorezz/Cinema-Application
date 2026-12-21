import 'package:cinema_app/features/title/data/mappers/watch_target_mapper.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fixed_clock.dart';

void main() {
  final mapper = WatchTargetMapper(
    clock: FixedClock(DateTime.utc(2026, 12, 18, 23, 30)),
  );

  Map<String, dynamic> resumeRow({Object? airDate = '2026-03-05'}) => {
    'episode_id': 31,
    'season_number': 1,
    'episode_number': 3,
    'air_date': airDate,
    'position_sec': 754,
    'is_continuation': true,
  };

  test('TC1: a get_resume_episode row maps to an EpisodeWatchTarget with the '
      'aired and current-year rules', () {
    expect(
      mapper.episodeFromRow(resumeRow()),
      EpisodeWatchTarget(
        episodeId: 31,
        seasonNumber: 1,
        episodeNumber: 3,
        isAired: true,
        isContinuation: true,
        airDate: DateTime.utc(2026, 3, 5),
      ),
    );

    final future = mapper.episodeFromRow(resumeRow(airDate: '2026-12-19'));
    expect(future.isAired, isFalse);
    expect(future.airsInCurrentYear, isTrue);

    final unknown = mapper.episodeFromRow(resumeRow(airDate: null));
    expect(unknown.isAired, isFalse);
    expect(unknown.airDate, isNull);

    final nextYear = mapper.episodeFromRow(resumeRow(airDate: '2027-03-05'));
    expect(nextYear.isAired, isFalse);
    expect(nextYear.airsInCurrentYear, isFalse);
  });

  test('TC2: movieFromRow continues only an unfinished row with a saved '
      'position', () {
    bool continues(Map<String, dynamic>? row) =>
        mapper.movieFromRow(7, row).isContinuation;

    expect(continues(null), isFalse);
    expect(continues({'position_sec': 0, 'is_finished': false}), isFalse);
    expect(continues({'position_sec': 120, 'is_finished': true}), isFalse);
    expect(
      mapper.movieFromRow(7, {'position_sec': 120, 'is_finished': false}),
      const MovieWatchTarget(titleId: 7, isContinuation: true),
    );
  });

  test('TC2a: broken types throw FormatException, not TypeError', () {
    expect(
      () => mapper.episodeFromRow({...resumeRow(), 'episode_id': '31'}),
      throwsFormatException,
    );
    expect(
      () => mapper.episodeFromRow(resumeRow(airDate: '2026/03/05')),
      throwsFormatException,
    );
    expect(
      () =>
          mapper.movieFromRow(7, {'position_sec': null, 'is_finished': false}),
      throwsFormatException,
    );
  });
}
