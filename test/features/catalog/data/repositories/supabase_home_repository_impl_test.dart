import 'dart:async';

import 'package:cinema_app/features/catalog/data/repositories/supabase_home_repository_impl.dart';
import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _MockSupabaseClient extends Mock implements sb.SupabaseClient;

class _MockGoTrueClient extends Mock implements sb.GoTrueClient;

class _MockSession extends Mock implements sb.Session;

class _FakeRpcBuilder<T> extends Fake implements sb.PostgrestFilterBuilder<T> {
  _FakeRpcBuilder(this._result);

  final Future<T> Function() _result;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(T value) onValue, {
    Function? onError,
  }) => _result().then(onValue, onError: onError);
}

void main() {
  late _MockSupabaseClient client;
  late _MockGoTrueClient auth;
  late SupabaseHomeRepositoryImpl repository;

  setUp(() {
    client = _MockSupabaseClient();
    auth = _MockGoTrueClient();
    when(() => client.auth).thenReturn(auth);
    when(() => auth.currentSession).thenReturn(null);
    repository = SupabaseHomeRepositoryImpl(client);
  });

  void stubRpc(Future<List<dynamic>> Function() result) =>
      when(() => client.rpc<List<dynamic>>(any(), params: any(named: 'params')))
          .thenAnswer((_) => _FakeRpcBuilder(result));

  test('TC2: continueWatching skips the RPC for guests and maps rows for a '
      'signed-in user', () async {
    stubRpc(
      () async => <dynamic>[
        <String, dynamic>{
          'title_id': 3,
          'title_type': 'movie',
          'title': 'Фильм',
          'poster_path': null,
          'episode_id': null,
          'season_number': null,
          'episode_number': null,
          'position_sec': 40,
        },
      ],
    );

    expect(await repository.continueWatching(), isEmpty);
    verifyNever(
      () => client.rpc<List<dynamic>>(any(), params: any(named: 'params')),
    );

    when(() => auth.currentSession).thenReturn(_MockSession());

    expect(await repository.continueWatching(), const [
      ContinueWatchingItem(
        titleId: 3,
        type: TitleType.movie,
        title: 'Фильм',
        positionSec: 40,
      ),
    ]);
    verify(
      () => client.rpc<List<dynamic>>(
        'get_continue_watching',
        params: any(named: 'params'),
      ),
    ).called(1);
  });

  test('TC3: transport errors map to CatalogNetworkFailure, server and row '
      'errors to CatalogUnknownFailure', () async {
    stubRpc(() async => throw Exception('XMLHttpRequest error'));
    await expectLater(
      repository.newEpisodes(),
      throwsA(isA<CatalogNetworkFailure>()),
    );

    stubRpc(
      () async =>
          throw const sb.PostgrestException(message: 'x', code: '22023'),
    );
    await expectLater(
      repository.popularTitles(),
      throwsA(isA<CatalogUnknownFailure>()),
    );

    stubRpc(
      () async => <dynamic>[
        <String, dynamic>{'id': 1, 'type': 'cartoon', 'title': 'X'},
      ],
    );
    await expectLater(
      repository.popularTitles(genreId: 16),
      throwsA(isA<CatalogUnknownFailure>()),
    );
  });
}
