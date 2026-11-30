import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/cubit/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  const u1 = AuthUser(id: 'u1', email: 'u1@cinema.local');
  const u2 = AuthUser(id: 'u2', email: 'u2@cinema.local');

  late _MockAuthRepository repository;
  late StreamController<AuthUser?> changes;

  setUp(() {
    repository = _MockAuthRepository();
    changes = StreamController<AuthUser?>();
    when(() => repository.authStateChanges()).thenAnswer((_) => changes.stream);
  });

  tearDown(() => changes.close());

  test('TC6: starts authenticated from the restored session', () async {
    when(() => repository.currentUser).thenReturn(u1);

    final cubit = AuthCubit(repository);
    addTearDown(cubit.close);

    expect(cubit.state, const AuthState.authenticated(u1));
  });

  blocTest<AuthCubit, AuthState>(
    'TC7: follows auth changes, including a user switch',
    setUp: () => when(() => repository.currentUser).thenReturn(null),
    build: () => AuthCubit(repository),
    act: (_) => changes
      ..add(u1)
      ..add(u2)
      ..add(null),
    expect: () => const [
      AuthState.authenticated(u1),
      AuthState.authenticated(u2),
      AuthState.unauthenticated(),
    ],
  );

  test('TC8: signOut rethrows the failure and close cancels the '
      'subscription', () async {
    when(() => repository.currentUser).thenReturn(u1);
    when(() => repository.signOut()).thenThrow(const AuthNetworkFailure());
    final cubit = AuthCubit(repository);

    await expectLater(cubit.signOut, throwsA(isA<AuthNetworkFailure>()));
    expect(cubit.state, const AuthState.authenticated(u1));

    expect(changes.hasListener, isTrue);
    await cubit.close();
    expect(changes.hasListener, isFalse);
  });
}
