import 'package:cinema_app/features/title/data/mappers/episode_mapper.dart';
import 'package:cinema_app/features/title/domain/entities/episode_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fixed_clock.dart';

void main() {
  final mapper = EpisodeMapper(
    clock: FixedClock(DateTime.utc(2026, 12, 18, 23, 30)),
  );

  Map<String, dynamic> row({
    Object? stillPath,
    Object? backdropPath,
    Object? name = 'Пилот',
    Object? runtime = 45,
    Object? airDate = '2024-03-12',
    Object? watchProgress,
  }) => {
    'id': 11,
    'episode_number': 1,
    'name': name,
    'still_path': stillPath,
    'runtime': runtime,
    'air_date': airDate,
    'seasons': {
      'season_number': 2,
      'title_id': 7,
      'titles': {'backdrop_path': backdropPath, 'is_published': true},
    },
    'watch_progress': ?watchProgress,
  };

  test('TC1: image falls back still → series backdrop → null and the fields '
      'are mapped', () {
    final withStill = mapper.fromRow(
      row(stillPath: '/still.jpg', backdropPath: '/backdrop.jpg'),
    );
    expect(withStill.imagePath, '/still.jpg');
    expect(withStill.id, 11);
    expect(withStill.seasonNumber, 2);
    expect(withStill.episodeNumber, 1);
    expect(withStill.name, 'Пилот');
    expect(withStill.runtimeMinutes, 45);
    expect(withStill.airDate, DateTime.utc(2024, 3, 12));

    expect(
      mapper.fromRow(row(backdropPath: '/backdrop.jpg')).imagePath,
      '/backdrop.jpg',
    );
    expect(mapper.fromRow(row()).imagePath, isNull);
  });

  test('TC1a: null name, runtime and air date stay null; a blank name is '
      'null; a row without seasons is a FormatException', () {
    final episode = mapper.fromRow(
      row(name: null, runtime: null, airDate: null),
    );
    expect(episode.name, isNull);
    expect(episode.runtimeMinutes, isNull);
    expect(episode.airDate, isNull);
    expect(mapper.fromRow(row(name: '   ')).name, isNull);

    expect(
      () => mapper.fromRow(row()..remove('seasons')),
      throwsFormatException,
    );
  });

  test('TC2: an episode is aired up to today in UTC; a future or missing air '
      'date is not aired', () {
    expect(mapper.fromRow(row(airDate: '2026-12-18')).isAired, isTrue);
    expect(mapper.fromRow(row(airDate: '2026-12-19')).isAired, isFalse);
    expect(mapper.fromRow(row(airDate: null)).isAired, isFalse);
  });

  test('TC2a: only an air date in another UTC year is marked as such', () {
    expect(
      mapper.fromRow(row(airDate: '2026-12-31')).airsInCurrentYear,
      isTrue,
    );
    expect(
      mapper.fromRow(row(airDate: '2027-01-05')).airsInCurrentYear,
      isFalse,
    );
    expect(mapper.fromRow(row(airDate: null)).airsInCurrentYear, isTrue);
  });

  test('TC3: progress is null without a row and maps the own row', () {
    expect(mapper.fromRow(row()).progress, isNull);
    expect(mapper.fromRow(row(watchProgress: <Object>[])).progress, isNull);

    final progress = mapper
        .fromRow(
          row(
            watchProgress: [
              {'position_sec': 600, 'duration_sec': 1200, 'is_finished': false},
            ],
          ),
        )
        .progress;
    expect(
      progress,
      const EpisodeProgress(
        positionSec: 600,
        durationSec: 1200,
        isFinished: false,
      ),
    );
    expect(progress?.fraction, 0.5);
  });
}
