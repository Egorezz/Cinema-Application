import 'dart:async';

import 'package:cinema_app/features/title/data/mappers/episode_mapper.dart';
import 'package:cinema_app/features/title/data/repositories/supabase_episodes_repository_impl.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../../helpers/fixed_clock.dart';

class _MockSupabaseClient extends Mock implements sb.SupabaseClient;

class _MockGoTrueClient extends Mock implements sb.GoTrueClient;

class _MockUser extends Mock implements sb.User;

class _FakeQueryBuilder extends Fake implements sb.SupabaseQueryBuilder {
  _FakeQueryBuilder(this._builder);

  final _RecordingFilterBuilder _builder;

  @override
  sb.PostgrestFilterBuilder<sb.PostgrestList> select([String columns = '*']) {
    _builder.calls.add('select($columns)');
    return _builder;
  }
}

class _RecordingFilterBuilder extends Fake
    implements sb.PostgrestFilterBuilder<sb.PostgrestList> {
  _RecordingFilterBuilder(this._result);

  final Future<sb.PostgrestList> Function() _result;
  final List<String> calls = [];

  @override
  sb.PostgrestFilterBuilder<sb.PostgrestList> eq(String column, Object value) {
    calls.add('eq($column, $value)');
    return this;
  }

  @override
  sb.PostgrestTransformBuilder<sb.PostgrestList> order(
    String column, {
    bool ascending = false,
    bool nullsFirst = false,
    String? referencedTable,
  }) {
    calls.add('order($column, ascending: $ascending)');
    return _ListBuilder(_result);
  }

  @override
  sb.PostgrestTransformBuilder<sb.PostgrestMap?> maybeSingle() {
    calls.add('maybeSingle()');
    return _MaybeSingleBuilder(_result);
  }
}

class _MaybeSingleBuilder extends Fake
    implements sb.PostgrestTransformBuilder<sb.PostgrestMap?> {
  _MaybeSingleBuilder(this._result);

  final Future<sb.PostgrestList> Function() _result;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(sb.PostgrestMap? value) onValue, {
    Function? onError,
  }) => _result()
      .then((rows) => rows.firstOrNull)
      .then(onValue, onError: onError);
}

class _ListBuilder extends Fake
    implements sb.PostgrestTransformBuilder<sb.PostgrestList> {
  _ListBuilder(this._result);

  final Future<sb.PostgrestList> Function() _result;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(sb.PostgrestList value) onValue, {
    Function? onError,
  }) => _result().then(onValue, onError: onError);
}

void main() {
  const base =
      'id, episode_number, name, still_path, runtime, air_date, '
      'seasons!inner(season_number, title_id, '
      'titles!inner(backdrop_path, is_published))';

  late _MockSupabaseClient client;
  late _MockGoTrueClient auth;
  late SupabaseEpisodesRepositoryImpl repository;

  setUp(() {
    client = _MockSupabaseClient();
    auth = _MockGoTrueClient();
    when(() => client.auth).thenReturn(auth);
    when(() => auth.currentUser).thenReturn(null);
    repository = SupabaseEpisodesRepositoryImpl(
      client,
      mapper: EpisodeMapper(clock: FixedClock(DateTime.utc(2026, 12, 18))),
    );
  });

  List<String> stubEpisodes(Future<sb.PostgrestList> Function() result) {
    final builder = _RecordingFilterBuilder(result);
    when(() => client.from('episodes'))
        .thenAnswer((_) => _FakeQueryBuilder(builder));
    return builder.calls;
  }

  test('TC4: a guest selects without progress, a signed-in user embeds own '
      'progress; both filter by title, season and published, ordered by '
      'episode number', () async {
    var calls = stubEpisodes(
      () async => [
        {
          'id': 11,
          'episode_number': 1,
          'name': 'Пилот',
          'still_path': null,
          'runtime': 45,
          'air_date': '2024-03-12',
          'seasons': {
            'season_number': 2,
            'title_id': 7,
            'titles': {'backdrop_path': '/b.jpg', 'is_published': true},
          },
        },
      ],
    );

    final episodes = await repository.getSeasonEpisodes(
      titleId: 7,
      seasonNumber: 2,
    );

    const filters = [
      'eq(seasons.title_id, 7)',
      'eq(seasons.season_number, 2)',
      'eq(seasons.titles.is_published, true)',
      'order(episode_number, ascending: true)',
    ];
    expect(calls, ['select($base)', ...filters]);
    expect(episodes.single.id, 11);
    expect(episodes.single.imagePath, '/b.jpg');

    when(() => auth.currentUser).thenReturn(_MockUser());
    calls = stubEpisodes(() async => []);

    await repository.getSeasonEpisodes(titleId: 7, seasonNumber: 2);

    const progress = 'watch_progress(position_sec, duration_sec, is_finished)';
    expect(calls, ['select($base, $progress)', ...filters]);
  });

  test('TC5: a transport error maps to TitleNetworkFailure', () async {
    stubEpisodes(() async => throw Exception('XMLHttpRequest error'));

    await expectLater(
      repository.getSeasonEpisodes(titleId: 7, seasonNumber: 2),
      throwsA(isA<TitleNetworkFailure>()),
    );
  });

  test('TC201: getEpisodeSeason filters by id and published and maps the row, '
      'no row gives null, errors map to failures', () async {
    const seasonColumns =
        'seasons!inner(season_number, title_id, titles!inner(is_published))';
    final calls = stubEpisodes(
      () async => [
        {
          'seasons': {
            'season_number': 0,
            'title_id': 5,
            'titles': {'is_published': true},
          },
        },
      ],
    );

    expect(await repository.getEpisodeSeason(2), (titleId: 5, seasonNumber: 0));
    expect(calls, [
      'select($seasonColumns)',
      'eq(id, 2)',
      'eq(seasons.titles.is_published, true)',
      'maybeSingle()',
    ]);

    stubEpisodes(() async => []);
    expect(await repository.getEpisodeSeason(2), isNull);

    stubEpisodes(() async => throw Exception('XMLHttpRequest error'));
    await expectLater(
      repository.getEpisodeSeason(2),
      throwsA(isA<TitleNetworkFailure>()),
    );

    stubEpisodes(
      () async => [
        {
          'seasons': {'season_number': 'one', 'title_id': 5},
        },
      ],
    );
    await expectLater(
      repository.getEpisodeSeason(2),
      throwsA(isA<TitleUnknownFailure>()),
    );
  });
}
