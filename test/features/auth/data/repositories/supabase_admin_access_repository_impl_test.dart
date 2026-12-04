import 'dart:async';

import 'package:cinema_app/features/auth/data/repositories/supabase_admin_access_repository_impl.dart';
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
  late SupabaseAdminAccessRepositoryImpl repository;

  setUp(() {
    client = _MockSupabaseClient();
    repository = SupabaseAdminAccessRepositoryImpl(client);
  });

  void stubRpc(Future<bool> Function() result) =>
      when(() => client.rpc<bool>('is_admin'))
          .thenAnswer((_) => _FakeRpcBuilder(result));

  test('TC13: isAdmin returns the RPC result and rethrows its error', () async {
    stubRpc(() async => true);
    expect(await repository.isAdmin(), isTrue);

    stubRpc(() async => false);
    expect(await repository.isAdmin(), isFalse);

    const error = sb.PostgrestException(message: 'boom');
    stubRpc(() async => throw error);
    await expectLater(repository.isAdmin(), throwsA(error));
  });
}
