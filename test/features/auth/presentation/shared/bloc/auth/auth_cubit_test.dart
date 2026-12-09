import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  const u1 = AuthUser(id: 'u1', email: 'u1@cinema.local');
  const u2 = AuthUser(id: 'u2', email: 'u2@cinema.local');

  late _MockAuthRepository repository;
  late StreamController<AuthUser?> changes;
  late StreamController<void> recoveries;

  setUp(() {
    repository = _MockAuthRepository();
    changes = StreamController<AuthUser?>();
    recoveries = StreamController<void>();
    when(() => repository.authStateChanges()).thenAnswer((_) => changes.stream);
    when(() => repository.passwordRecoveryRequests())
        .thenAnswer((_) => recoveries.stream);
  });

  tearDown(() async {
    await changes.close();
    await recoveries.close();
  });

  blocTest<AuthCubit, AuthState>(
    'TC45: a recovery request flags the signed-in user until finished or '
    'signed out',
    setUp: () => when(() => repository.currentUser).thenReturn(u1),
    build: () => AuthCubit(repository),
    act: (cubit) async {
      recoveries.add(null);
      await pumpEventQueue();
      changes.add(u1);
      await pumpEventQueue();
      cubit.finishPasswordRecovery();
      recoveries.add(null);
      await pumpEventQueue();
      changes.add(null);
    },
    expect: () => const [
      AuthState.authenticated(u1, recoveringPassword: true),
      AuthState.authenticated(u1),
      AuthState.authenticated(u1, recoveringPassword: true),
      AuthState.unauthenticated(),
    ],
  );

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
