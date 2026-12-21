import 'dart:async';

import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/data/mappers/watch_target_mapper.dart';
import 'package:cinema_app/features/title/data/repositories/supabase_watch_target_repository_impl.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../../helpers/fixed_clock.dart';

class _MockSupabaseClient extends Mock implements sb.SupabaseClient;

class _MockGoTrueClient extends Mock implements sb.GoTrueClient;

class _MockUser extends Mock implements sb.User;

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
  late _MockGoTrueClient auth;
  late SupabaseWatchTargetRepositoryImpl repository;

  setUp(() {
    client = _MockSupabaseClient();
    auth = _MockGoTrueClient();
    when(() => client.auth).thenReturn(auth);
    when(() => auth.currentUser).thenReturn(null);
    repository = SupabaseWatchTargetRepositoryImpl(
      client,
      mapper: WatchTargetMapper(clock: FixedClock(DateTime.utc(2026, 12, 18))),
    );
  });

  void stubRpc(Future<List<dynamic>> Function() result) =>
      when(() => client.rpc<List<dynamic>>(any(), params: any(named: 'params')))
          .thenAnswer((_) => _FakeRpcBuilder(result));

  test('TC3: series calls get_resume_episode with the title id; one row maps '
      'to a target, no rows to null', () async {
    stubRpc(
      () async => <dynamic>[
        <String, dynamic>{
          'episode_id': 31,
          'season_number': 1,
          'episode_number': 3,
          'air_date': '2026-03-05',
          'position_sec': 754,
          'is_continuation': true,
        },
      ],
    );

    final target = await repository.getWatchTarget(
      titleId: 7,
      type: TitleType.series,
    );

    verify(
      () => client.rpc<List<dynamic>>(
        'get_resume_episode',
        params: {'p_title_id': 7},
      ),
    ).called(1);
    expect(
      target,
      EpisodeWatchTarget(
        episodeId: 31,
        seasonNumber: 1,
        episodeNumber: 3,
        isAired: true,
        isContinuation: true,
        airDate: DateTime.utc(2026, 3, 5),
      ),
    );

    stubRpc(() async => <dynamic>[]);

    expect(
      await repository.getWatchTarget(titleId: 7, type: TitleType.series),
      isNull,
    );
  });

  test('TC4: a guest movie gets "watch" without a request; a signed-in user '
      'reads the own watch_progress row', () async {
    final guest = await repository.getWatchTarget(
      titleId: 7,
      type: TitleType.movie,
    );

    expect(guest, const MovieWatchTarget(titleId: 7, isContinuation: false));
    verifyNever(() => client.from(any()));

    final user = _MockUser();
    when(() => user.id).thenReturn('uid-1');
    when(() => auth.currentUser).thenReturn(user);
    final builder = _RecordingFilterBuilder(
      () async => {'position_sec': 120, 'is_finished': false},
    );
    when(() => client.from('watch_progress'))
        .thenAnswer((_) => _FakeQueryBuilder(builder));

    final signedIn = await repository.getWatchTarget(
      titleId: 7,
      type: TitleType.movie,
    );

    expect(builder.calls, [
      'select(position_sec, is_finished)',
      'eq(user_id, uid-1)',
      'eq(title_id, 7)',
      'maybeSingle()',
    ]);
    expect(signedIn, const MovieWatchTarget(titleId: 7, isContinuation: true));
  });

  test(
    'TC5: a transport error from the RPC maps to TitleNetworkFailure',
    () async {
      stubRpc(() async => throw Exception('offline'));

      await expectLater(
        repository.getWatchTarget(titleId: 7, type: TitleType.series),
        throwsA(isA<TitleNetworkFailure>()),
      );
    },
  );
}
