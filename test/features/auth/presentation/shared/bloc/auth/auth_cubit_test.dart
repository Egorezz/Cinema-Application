import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_user.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_out.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_auth_user.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_password_recovery.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetCurrentUser extends Mock implements GetCurrentUser;

class _MockWatchAuthUser extends Mock implements WatchAuthUser;

class _MockWatchPasswordRecovery extends Mock implements WatchPasswordRecovery;

class _MockSignOut extends Mock implements SignOut;

void main() {
  const u1 = AuthUser(id: 'u1', email: 'u1@cinema.local');
  const u2 = AuthUser(id: 'u2', email: 'u2@cinema.local');

  late _MockGetCurrentUser getCurrentUser;
  late _MockWatchAuthUser watchAuthUser;
  late _MockWatchPasswordRecovery watchPasswordRecovery;
  late _MockSignOut signOut;
  late StreamController<AuthUser?> changes;
  late StreamController<void> recoveries;

  setUp(() {
    getCurrentUser = _MockGetCurrentUser();
    watchAuthUser = _MockWatchAuthUser();
    watchPasswordRecovery = _MockWatchPasswordRecovery();
    signOut = _MockSignOut();
    changes = StreamController<AuthUser?>();
    recoveries = StreamController<void>();
    when(() => watchAuthUser()).thenAnswer((_) => changes.stream);
    when(() => watchPasswordRecovery()).thenAnswer((_) => recoveries.stream);
  });

  tearDown(() async {
    await changes.close();
    await recoveries.close();
  });

  AuthCubit buildCubit() => AuthCubit(
    getCurrentUser: getCurrentUser,
    watchAuthUser: watchAuthUser,
    watchPasswordRecovery: watchPasswordRecovery,
    signOut: signOut,
  );

  group('TC14: AuthCubit over auth use cases', () {
    blocTest<AuthCubit, AuthState>(
      'TC45: a recovery request flags the signed-in user until finished or '
      'signed out',
      setUp: () => when(() => getCurrentUser()).thenReturn(u1),
      build: buildCubit,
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
      when(() => getCurrentUser()).thenReturn(u1);

      final cubit = buildCubit();
      addTearDown(cubit.close);

      expect(cubit.state, const AuthState.authenticated(u1));
    });

    blocTest<AuthCubit, AuthState>(
      'TC7: follows auth changes, including a user switch',
      setUp: () => when(() => getCurrentUser()).thenReturn(null),
      build: buildCubit,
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

    test('TC8: signOut delegates and rethrows the failure, close cancels the '
        'subscription', () async {
      when(() => getCurrentUser()).thenReturn(u1);
      when(() => signOut()).thenThrow(const AuthNetworkFailure());
      final cubit = buildCubit();

      await expectLater(cubit.signOut, throwsA(isA<AuthNetworkFailure>()));
      verify(() => signOut()).called(1);
      expect(cubit.state, const AuthState.authenticated(u1));

      expect(changes.hasListener, isTrue);
      await cubit.close();
      expect(changes.hasListener, isFalse);
    });
  });
}
