import 'dart:async';

import 'package:cinema_app/features/player/data/repositories/supabase_episode_navigation_repository_impl.dart';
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

  test('TC164: neighbours calls both RPCs with the episode id and maps '
      'null to no neighbour', () async {
    stubRpc('get_prev_episode', () async => 4);
    stubRpc('get_next_episode', () async => null);

    final neighbours = await repository.neighbours(5);

    expect(neighbours.previousId, 4);
    expect(neighbours.nextId, isNull);
    for (final name in ['get_prev_episode', 'get_next_episode']) {
      verify(() => client.rpc<dynamic>(name, params: {'p_episode_id': 5}))
          .called(1);
    }
  });

  test('TC165: an RPC error or a non-numeric value maps to '
      'PlayerUnknownFailure', () async {
    stubRpc('get_prev_episode', () async => 4);
    stubRpc(
      'get_next_episode',
      () => Future.error(const sb.PostgrestException(message: 'denied')),
    );
    await expectLater(
      repository.neighbours(5),
      throwsA(isA<PlayerUnknownFailure>()),
    );

    stubRpc('get_next_episode', () async => 'six');
    await expectLater(
      repository.neighbours(5),
      throwsA(isA<PlayerUnknownFailure>()),
    );
  });
}
