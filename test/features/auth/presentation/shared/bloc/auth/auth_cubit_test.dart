import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/user_access.dart';
import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/usecases/acknowledge_recovery_moved_away.dart';
import 'package:cinema_app/features/auth/domain/usecases/cancel_password_recovery.dart';
import 'package:cinema_app/features/auth/domain/usecases/finish_password_recovery.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_session.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_recovery_moved_away_pending.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_out.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_recovery_moved_away.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_session.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/recovery_exit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetCurrentSession extends Mock implements GetCurrentSession;

class _MockWatchSession extends Mock implements WatchSession;

class _MockFinishPasswordRecovery extends Mock
    implements FinishPasswordRecovery;

class _MockSignOut extends Mock implements SignOut;

class _MockCancelPasswordRecovery extends Mock
    implements CancelPasswordRecovery;

class _MockGetRecoveryMovedAwayPending extends Mock
    implements GetRecoveryMovedAwayPending;

class _MockAcknowledgeRecoveryMovedAway extends Mock
    implements AcknowledgeRecoveryMovedAway;

class _MockWatchRecoveryMovedAway extends Mock
    implements WatchRecoveryMovedAway;

void main() {
  const u1 = AuthUser(id: 'u1', email: 'u1@cinema.local');
  const admin = UserAccess(canOpenAdmin: true);

  late _MockGetCurrentSession getCurrentSession;
  late _MockWatchSession watchSession;
  late _MockFinishPasswordRecovery finishPasswordRecovery;
  late _MockSignOut signOut;
  late _MockCancelPasswordRecovery cancelPasswordRecovery;
  late _MockWatchRecoveryMovedAway watchRecoveryMovedAway;
  late _MockGetRecoveryMovedAwayPending getRecoveryMovedAwayPending;
  late _MockAcknowledgeRecoveryMovedAway acknowledgeRecoveryMovedAway;
  late StreamController<UserSession> sessions;
  late StreamController<void> movedAway;

  setUp(() {
    getCurrentSession = _MockGetCurrentSession();
    watchSession = _MockWatchSession();
    finishPasswordRecovery = _MockFinishPasswordRecovery();
    signOut = _MockSignOut();
    cancelPasswordRecovery = _MockCancelPasswordRecovery();
    watchRecoveryMovedAway = _MockWatchRecoveryMovedAway();
    getRecoveryMovedAwayPending = _MockGetRecoveryMovedAwayPending();
    acknowledgeRecoveryMovedAway = _MockAcknowledgeRecoveryMovedAway();
    when(() => getRecoveryMovedAwayPending()).thenReturn(false);
    sessions = StreamController<UserSession>();
    movedAway = StreamController<void>();
    when(() => watchSession()).thenAnswer((_) => sessions.stream);
    when(() => watchRecoveryMovedAway()).thenAnswer((_) => movedAway.stream);
    when(() => getCurrentSession()).thenReturn(const UserSession.guest());
  });

  tearDown(() async {
    await sessions.close();
    await movedAway.close();
  });

  AuthCubit buildCubit() => AuthCubit(
    getCurrentSession: getCurrentSession,
    watchSession: watchSession,
    watchRecoveryMovedAway: watchRecoveryMovedAway,
    finishPasswordRecovery: finishPasswordRecovery,
    cancelPasswordRecovery: cancelPasswordRecovery,
    signOut: signOut,
    getRecoveryMovedAwayPending: getRecoveryMovedAwayPending,
    acknowledgeRecoveryMovedAway: acknowledgeRecoveryMovedAway,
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

  group('TC139: recovery exit is decided by the session stream', () {
    const none = UserAccess.none();
    const recovering = UserSession.signedIn(
      u1,
      access: none,
      recoveringPassword: true,
    );

    AuthCubit recoveringCubit() {
      when(() => getCurrentSession()).thenReturn(recovering);
      final cubit = buildCubit();
      addTearDown(cubit.close);
      return cubit;
    }

    test('(a) regression — cancel completes while the session is still '
        'recovering; the later guest session exits', () async {
      when(() => cancelPasswordRecovery()).thenAnswer((_) async {});
      final cubit = recoveringCubit();

      await cubit.cancelPasswordRecovery();
      sessions.add(recovering);
      await pumpEventQueue();

      expect(cubit.state.recoveryExit, RecoveryExit.none);

      sessions.add(const UserSession.guest());
      await pumpEventQueue();

      expect(
        cubit.state,
        const AuthState.unauthenticated(recoveryExit: RecoveryExit.cancelled),
      );
    });

    test('(b) a kept cancel exits on the signed-in session', () async {
      when(() => cancelPasswordRecovery()).thenAnswer((_) async {});
      final cubit = recoveringCubit();

      await cubit.cancelPasswordRecovery();
      sessions.add(const UserSession.signedIn(u1, access: none));
      await pumpEventQueue();

      expect(
        cubit.state,
        const AuthState.authenticated(u1, recoveryExit: RecoveryExit.cancelled),
      );
    });

    test('(c) a finished recovery does not exit', () async {
      final cubit = recoveringCubit()..finishPasswordRecovery();

      sessions.add(const UserSession.signedIn(u1, access: none));
      await pumpEventQueue();

      expect(cubit.state.recoveryExit, RecoveryExit.none);
    });

    test('(d) moved away exits until acknowledged', () async {
      final cubit = recoveringCubit();

      movedAway.add(null);
      await pumpEventQueue();

      expect(cubit.state.recoveryExit, RecoveryExit.movedAway);

      cubit.acknowledgeRecoveryExit();

      expect(cubit.state.recoveryExit, RecoveryExit.none);
    });

    test('(e) a failing cancel exposes the failure and never exits', () async {
      when(() => cancelPasswordRecovery())
          .thenAnswer((_) async => throw const AuthNetworkFailure());
      final cubit = recoveringCubit();

      await cubit.cancelPasswordRecovery();

      expect(cubit.state.signOutFailure, const AuthNetworkFailure());

      sessions.add(const UserSession.guest());
      await pumpEventQueue();

      expect(cubit.state.recoveryExit, RecoveryExit.none);
    });
  });

  test('TC148: a moved-away event that arrived before the cubit existed '
      'is shown and then cleared on acknowledge', () {
    when(() => getRecoveryMovedAwayPending()).thenReturn(true);
    final cubit = buildCubit();

    expect(cubit.state.recoveryExit, RecoveryExit.movedAway);

    cubit.acknowledgeRecoveryExit();

    expect(cubit.state.recoveryExit, RecoveryExit.none);
    verify(() => acknowledgeRecoveryMovedAway()).called(1);
  });
}
