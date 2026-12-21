import 'dart:async';

import 'package:cinema_app/features/player/data/repositories/supabase_episode_navigation_repository_impl.dart';
import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _MockSupabaseClient extends Mock implements sb.SupabaseClient;

class _FakeRpcBuilder<T> extends Fake implements sb.PostgrestFilterBuilder<T> {
  _FakeRpcBuilder(this._result);

  final Future<T> Function() _result;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(T value) onValue, {
    Function? onError,
  }) => _result().then(onValue, onError: onError);
}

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

  final Future<sb.PostgrestMap?> Function() _result;
  final List<String> calls = [];

  @override
  sb.PostgrestFilterBuilder<sb.PostgrestList> eq(String column, Object value) {
    calls.add('eq($column, $value)');
    return this;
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

  final Future<sb.PostgrestMap?> Function() _result;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(sb.PostgrestMap? value) onValue, {
    Function? onError,
  }) => _result().then(onValue, onError: onError);
}

void main() {
  late _MockSupabaseClient client;
  late SupabaseEpisodeNavigationRepositoryImpl repository;

  setUp(() {
    client = _MockSupabaseClient();
    repository = SupabaseEpisodeNavigationRepositoryImpl(client);
  });

  void stubRpc(String name, Future<dynamic> Function() result) =>
      when(() => client.rpc<dynamic>(name, params: any(named: 'params')))
          .thenAnswer((_) => _FakeRpcBuilder<dynamic>(result));

  List<String> stubEpisodes(Future<sb.PostgrestMap?> Function() result) {
    final builder = _RecordingFilterBuilder(result);
    when(() => client.from('episodes'))
        .thenAnswer((_) => _FakeQueryBuilder(builder));
    return builder.calls;
  }

  const seasonRow = {
    'seasons': {'title_id': 5, 'season_number': 2},
  };

  test('TC164: navigation calls both RPCs with the episode id and maps '
      'null to no neighbour', () async {
    stubRpc('get_prev_episode', () async => 4);
    stubRpc('get_next_episode', () async => null);
    stubEpisodes(() async => seasonRow);

    final navigation = await repository.navigation(5);

    expect(navigation.previousId, 4);
    expect(navigation.nextId, isNull);
    for (final name in ['get_prev_episode', 'get_next_episode']) {
      verify(() => client.rpc<dynamic>(name, params: {'p_episode_id': 5}))
          .called(1);
    }
  });

  test('TC165: an RPC error, a select error or a non-numeric value maps to '
      'PlayerUnknownFailure', () async {
    stubRpc('get_prev_episode', () async => 4);
    stubEpisodes(() async => seasonRow);
    stubRpc(
      'get_next_episode',
      () => Future.error(const sb.PostgrestException(message: 'denied')),
    );
    await expectLater(
      repository.navigation(5),
      throwsA(isA<PlayerUnknownFailure>()),
    );

    stubRpc('get_next_episode', () async => 'six');
    await expectLater(
      repository.navigation(5),
      throwsA(isA<PlayerUnknownFailure>()),
    );

    stubRpc('get_next_episode', () async => 6);
    stubEpisodes(
      () => Future.error(const sb.PostgrestException(message: 'denied')),
    );
    await expectLater(
      repository.navigation(5),
      throwsA(isA<PlayerUnknownFailure>()),
    );
  });

  test('TC178: navigation adds the title and season of the episode, '
      'a missing row leaves them empty', () async {
    stubRpc('get_prev_episode', () async => 9);
    stubRpc('get_next_episode', () async => 6);
    final calls = stubEpisodes(() async => seasonRow);

    final navigation = await repository.navigation(2);

    expect(
      navigation,
      const EpisodeNavigation(
        titleId: 5,
        seasonNumber: 2,
        previousId: 9,
        nextId: 6,
      ),
    );
    expect(calls, [
      'select(seasons!inner(title_id, season_number))',
      'eq(id, 2)',
      'maybeSingle()',
    ]);

    stubEpisodes(() async => null);
    final withoutRow = await repository.navigation(2);

    expect(withoutRow.titleId, isNull);
    expect(withoutRow.seasonNumber, isNull);
  });
}
