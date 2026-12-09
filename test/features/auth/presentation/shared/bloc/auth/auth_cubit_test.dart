import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/user_access.dart';
import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/usecases/finish_password_recovery.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_session.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_out.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_session.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetCurrentSession extends Mock implements GetCurrentSession;

class _MockWatchSession extends Mock implements WatchSession;

class _MockFinishPasswordRecovery extends Mock
    implements FinishPasswordRecovery;

class _MockSignOut extends Mock implements SignOut;

void main() {
  const u1 = AuthUser(id: 'u1', email: 'u1@cinema.local');
  const admin = UserAccess(canOpenAdmin: true);

  late _MockGetCurrentSession getCurrentSession;
  late _MockWatchSession watchSession;
  late _MockFinishPasswordRecovery finishPasswordRecovery;
  late _MockSignOut signOut;
  late StreamController<UserSession> sessions;

  setUp(() {
    getCurrentSession = _MockGetCurrentSession();
    watchSession = _MockWatchSession();
    finishPasswordRecovery = _MockFinishPasswordRecovery();
    signOut = _MockSignOut();
    sessions = StreamController<UserSession>();
    when(() => watchSession()).thenAnswer((_) => sessions.stream);
    when(() => getCurrentSession()).thenReturn(const UserSession.guest());
  });

  tearDown(() => sessions.close());

  AuthCubit buildCubit() => AuthCubit(
    getCurrentSession: getCurrentSession,
    watchSession: watchSession,
    finishPasswordRecovery: finishPasswordRecovery,
    signOut: signOut,
  );

  group('TC75: AuthCubit mirrors the session', () {
    blocTest<AuthCubit, AuthState>(
      'maps every session event 1:1',
      build: buildCubit,
      act: (_) => sessions
        ..add(
          const UserSession.signedIn(
            u1,
            access: admin,
            recoveringPassword: true,
          ),
        )
        ..add(const UserSession.guest()),
      expect: () => const [
        AuthState.authenticated(u1, access: admin, recoveringPassword: true),
        AuthState.unauthenticated(),
      ],
    );

    test('starts from the current session', () async {
      when(() => getCurrentSession())
          .thenReturn(const UserSession.signedIn(u1, access: admin));

      final cubit = buildCubit();
      addTearDown(cubit.close);

      expect(cubit.state, const AuthState.authenticated(u1, access: admin));
    });

    test('finishPasswordRecovery calls the use case', () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      cubit.finishPasswordRecovery();

      verify(() => finishPasswordRecovery()).called(1);
    });
  });

  test('TC76: a failed signOut completes normally and exposes the failure; '
      'close cancels the subscription', () async {
    when(() => getCurrentSession())
        .thenReturn(const UserSession.signedIn(u1, access: UserAccess.none()));
    when(() => signOut()).thenThrow(const AuthNetworkFailure());
    final cubit = buildCubit();

    await cubit.signOut();

    verify(() => signOut()).called(1);
    expect(
      cubit.state,
      const AuthState.authenticated(u1, signOutFailure: AuthNetworkFailure()),
    );
    expect(sessions.hasListener, isTrue);
    await cubit.close();
    expect(sessions.hasListener, isFalse);
  });

  blocTest<AuthCubit, AuthState>(
    'TC89: a repeated identical sign-out failure is a new state',
    setUp: () {
      when(
        () => getCurrentSession(),
      ).thenReturn(const UserSession.signedIn(u1, access: UserAccess.none()));
      when(() => signOut()).thenThrow(const AuthNetworkFailure());
    },
    build: buildCubit,
    act: (cubit) async {
      await cubit.signOut();
      await cubit.signOut();
    },
    expect: () => const [
      AuthState.authenticated(u1, signOutFailure: AuthNetworkFailure()),
      AuthState.authenticated(u1),
      AuthState.authenticated(u1, signOutFailure: AuthNetworkFailure()),
    ],
  );
}
