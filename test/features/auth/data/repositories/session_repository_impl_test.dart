import 'dart:async';

import 'package:cinema_app/core/utils/clock.dart';
import 'package:cinema_app/features/auth/data/repositories/session_repository_impl.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/recovery_launch.dart';
import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:cinema_app/features/auth/domain/entities/user_access.dart';
import 'package:cinema_app/features/auth/domain/entities/user_role.dart';
import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/usecases/resolve_user_access.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_password_recovery.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/fake_recovery_marker_repository.dart';
import '../../../../helpers/fixed_clock.dart';

void main() {
  const a = AuthUser(id: 'a', email: 'a@cinema.local');
  const b = AuthUser(id: 'b', email: 'b@cinema.local');
  const admin = UserAccess(canOpenAdmin: true);
  const none = UserAccess.none();
  const guest = UserSession.guest();

  final now = DateTime.utc(2026, 12, 10, 12);
  final markerA = RecoveryMarker(userId: 'a', tabId: 'tab-1', startedAt: now);
  final markerB = RecoveryMarker(userId: 'b', tabId: 'tab-1', startedAt: now);
  final foreignA = RecoveryMarker(userId: 'a', tabId: 'tab-2', startedAt: now);
  final foreignB = RecoveryMarker(userId: 'b', tabId: 'tab-2', startedAt: now);
  final foreignPending = RecoveryMarker(tabId: 'tab-2', startedAt: now);
  final ownPending = RecoveryMarker(tabId: 'tab-1', startedAt: now);

  late FakeAuthRepository auth;
  late FakeUserRoleRepository roles;
  late FakeRecoveryMarkerRepository marker;
  late FixedClock clock;
  late SessionRepositoryImpl repository;
  late List<UserSession> emitted;

  RecoveryMarker markerOfA({required Duration age, bool kept = false}) =>
      RecoveryMarker(
        userId: 'a',
        tabId: 'tab-1',
        startedAt: now.subtract(age),
        kept: kept,
      );

  void create({
    AuthUser? user,
    UserRole role = UserRole.user,
    RecoveryMarker? stored,
    String? shownUserId,
  }) {
    auth = FakeAuthRepository(user: user);
    roles = FakeUserRoleRepository(role: role);
    marker = FakeRecoveryMarkerRepository(
      initial: stored,
      initialShownUserId: shownUserId,
    );
    clock = FixedClock(now);
    repository = SessionRepositoryImpl(
      authRepository: auth,
      resolveUserAccess: ResolveUserAccess(repository: roles),
      watchPasswordRecovery: WatchPasswordRecovery(
        repository: auth,
        launch: RecoveryLaunch(
          Uri.parse('http://localhost:3000/reset-password?code=x'),
        ),
      ),
      recoveryMarker: marker,
      clock: clock,
    );
    emitted = [];
    repository.changes().listen(emitted.add, onError: (Object _) {});
    addTearDown(repository.dispose);
  }

  Future<void> start({
    AuthUser? user,
    UserRole role = UserRole.user,
    RecoveryMarker? stored,
    String? shownUserId,
  }) async {
    create(user: user, role: role, stored: stored, shownUserId: shownUserId);
    await repository.restore();
    await pumpEventQueue();
    emitted.clear();
  }

  Completer<UserRole> holdRoleFetch() {
    final pending = Completer<UserRole>();
    roles.pending = pending;
    return pending;
  }

  Completer<UserRole> holdNextRoleFetch() => roles.holdNext();

  Future<void> startLaunching({
    required RecoveryMarker stored,
    void Function()? beforeRecovery,
    bool recovers = true,
  }) async {
    create(user: a, stored: stored);
    final fetch = holdNextRoleFetch();
    final restoring = repository.restore();
    await pumpEventQueue();
    beforeRecovery?.call();
    await pumpEventQueue();
    if (recovers) auth.emitRecovery(a);
    await pumpEventQueue();
    fetch.complete(UserRole.user);
    await restoring;
    await pumpEventQueue();
    emitted.clear();
  }

  test('TC120: regression — a user switch during the restore fetch '
      'publishes only the latest user', () async {
    create(user: a, role: UserRole.admin);
    final forA = holdNextRoleFetch();
    final forB = holdNextRoleFetch();

    final restoring = repository.restore();
    await pumpEventQueue();
    auth.emit(b);
    await pumpEventQueue();
    forB.complete(UserRole.user);
    await restoring;

    expect(forA.isCompleted, isFalse);
    expect(repository.current, const UserSession.signedIn(b, access: none));

    forA.complete(UserRole.admin);
    await pumpEventQueue();

    expect(emitted, [const UserSession.signedIn(b, access: none)]);
    expect(repository.current, const UserSession.signedIn(b, access: none));
  });

  group('TC121: restore settles on sign-out and on a failing role fetch', () {
    test('(a) sign-out while the start fetch is pending', () async {
      create(user: a, role: UserRole.admin);
      final forA = holdNextRoleFetch();

      final restoring = repository.restore();
      await pumpEventQueue();
      auth.emit(null);
      await restoring;

      expect(repository.current, guest);

      forA.complete(UserRole.admin);
      await pumpEventQueue();

      expect(emitted.where((session) => session.user == a), isEmpty);
      expect(repository.current, guest);
    });

    test('(b) a throwing role repository does not hang restore', () async {
      create(user: a);
      roles.error = Exception('role fetch failed');

      await repository.restore();

      expect(repository.current, const UserSession.signedIn(a, access: none));
    });
  });

  test('TC72: restore loads the user with access once; a replay of the same '
      'user emits nothing and does not fetch again', () async {
    await start(user: a, role: UserRole.admin);

    expect(repository.current, const UserSession.signedIn(a, access: admin));
    expect(roles.calls, 1);

    auth.emit(a);
    await pumpEventQueue();

    expect(emitted, isEmpty);
    expect(roles.calls, 1);
  });

  test('TC73: a new user is emitted once after the fetch; sign-out emits '
      'guest without a fetch', () async {
    await start();
    final pending = holdRoleFetch();

    auth.emit(b);
    await pumpEventQueue();
    expect(emitted, isEmpty);

    pending.complete(UserRole.user);
    await pumpEventQueue();
    expect(emitted, [const UserSession.signedIn(b, access: none)]);

    auth.emit(null);
    await pumpEventQueue();
    expect(emitted.last, guest);
    expect(emitted, hasLength(2));
    expect(roles.calls, 1);
  });

  test('TC74: a role result that arrives after sign-out is dropped', () async {
    await start();
    final pending = holdRoleFetch();

    auth.emit(b);
    await pumpEventQueue();
    auth.emit(null);
    await pumpEventQueue();
    pending.complete(UserRole.admin);
    await pumpEventQueue();

    expect(emitted, isEmpty);
    expect(repository.current, guest);
  });

  test(
    'TC92: A -> B -> A ends with A; B -> B while pending fetches once',
    () async {
      await start(user: a, role: UserRole.admin);
      final forB = holdRoleFetch();
      auth.emit(b);
      await pumpEventQueue();
      final forA = holdRoleFetch();
      auth.emit(a);
      await pumpEventQueue();

      forB.complete(UserRole.admin);
      await pumpEventQueue();
      expect(emitted, [guest]);

      forA.complete(UserRole.user);
      await pumpEventQueue();
      expect(emitted, [guest, const UserSession.signedIn(a, access: none)]);
      expect(repository.current, const UserSession.signedIn(a, access: none));

      final callsBefore = roles.calls;
      final again = holdRoleFetch();
      const bRenamed = AuthUser(id: 'b', email: 'b2@cinema.local');
      auth
        ..emit(b)
        ..emit(bRenamed);
      await pumpEventQueue();
      again.complete(UserRole.user);
      await pumpEventQueue();

      expect(roles.calls, callsBefore + 1);
      expect(
        repository.current,
        const UserSession.signedIn(bRenamed, access: none),
      );
    },
  );

  test('TC97: an account switch publishes guest at once and the new user '
      'only with its own access', () async {
    await start(user: a, role: UserRole.admin);
    final pending = holdRoleFetch();

    auth.emit(b);
    await pumpEventQueue();

    expect(emitted, [guest]);
    expect(repository.current, guest);
    expect(repository.current.access.canOpenAdmin, isFalse);

    pending.complete(UserRole.user);
    await pumpEventQueue();

    expect(emitted, [guest, const UserSession.signedIn(b, access: none)]);
  });

  test('TC105: dispose while a role fetch is pending emits nothing and does '
      'not throw', () async {
    await start();
    final pending = holdRoleFetch();
    auth.emit(b);
    await pumpEventQueue();

    await repository.dispose();
    pending.complete(UserRole.admin);
    await pumpEventQueue();

    expect(emitted, isEmpty);
    expect(repository.finishPasswordRecovery, returnsNormally);
  });

  test('TC108: dispose during restore leaves no auth subscription', () async {
    auth = FakeAuthRepository(user: a);
    roles = FakeUserRoleRepository();
    final pending = holdRoleFetch();
    repository = SessionRepositoryImpl(
      authRepository: auth,
      resolveUserAccess: ResolveUserAccess(repository: roles),
      watchPasswordRecovery: WatchPasswordRecovery(
        repository: auth,
        launch: RecoveryLaunch(Uri.parse('http://localhost:3000/')),
      ),
      recoveryMarker: FakeRecoveryMarkerRepository(),
      clock: const Clock(),
    );
    emitted = [];
    repository.changes().listen(emitted.add);

    final restoring = repository.restore();
    await pumpEventQueue();
    await repository.dispose();
    pending.complete(UserRole.admin);
    await restoring;
    await pumpEventQueue();

    expect(emitted, isEmpty);
    expect(auth.hasAuthListener, isFalse);
  });

  test('TC107: a recovery event during the restore fetch marks the restored '
      'user as recovering', () async {
    auth = FakeAuthRepository(user: a);
    roles = FakeUserRoleRepository();
    final pending = holdRoleFetch();
    repository = SessionRepositoryImpl(
      authRepository: auth,
      resolveUserAccess: ResolveUserAccess(repository: roles),
      watchPasswordRecovery: WatchPasswordRecovery(
        repository: auth,
        launch: RecoveryLaunch(
          Uri.parse('http://localhost:3000/reset-password?code=x'),
        ),
      ),
      recoveryMarker: FakeRecoveryMarkerRepository(),
      clock: const Clock(),
    );
    addTearDown(repository.dispose);

    final restoring = repository.restore();
    await pumpEventQueue();
    auth.emitRecovery(a);
    await pumpEventQueue();
    pending.complete(UserRole.user);
    await restoring;

    expect(
      repository.current,
      const UserSession.signedIn(a, access: none, recoveringPassword: true),
    );
  });

  test('TC88: a second restore is a no-op; auth stream errors reach '
      'changes()', () async {
    await start(user: a);
    await repository.restore();

    expect(roles.calls, 1);
    expect(auth.authStateChangesCalls, 1);
    expect(auth.recoveryRequestsCalls, 1);

    final error = StateError('auth stream failed');
    final delivered = expectLater(repository.changes(), emitsError(error));
    auth.emitAuthError(error);
    await delivered;
  });

  group('TC91: recovery is bound to the user of the event, in any order', () {
    test('(a) recovery(A) before user A', () async {
      await start();
      auth.emitRecovery(a);
      await pumpEventQueue();
      auth.emit(a);
      await pumpEventQueue();

      expect(
        repository.current,
        const UserSession.signedIn(a, access: none, recoveringPassword: true),
      );
    });

    test('(b) recovery(A) while A role fetch is pending', () async {
      await start();
      final pending = holdRoleFetch();
      auth.emit(a);
      await pumpEventQueue();
      auth.emitRecovery(a);
      await pumpEventQueue();
      pending.complete(UserRole.user);
      await pumpEventQueue();

      expect(
        repository.current,
        const UserSession.signedIn(a, access: none, recoveringPassword: true),
      );
    });

    test('(c) recovery(B) while A is current applies to B only', () async {
      await start(user: a);
      auth.emitRecovery(b);
      await pumpEventQueue();
      expect(repository.current.recoveringPassword, isFalse);

      auth.emit(b);
      await pumpEventQueue();

      expect(
        repository.current,
        const UserSession.signedIn(b, access: none, recoveringPassword: true),
      );
      expect(
        emitted.where((s) => s.user == a && s.recoveringPassword),
        isEmpty,
      );
    });

    test('(d) sign-out ends a recovery that was not applied yet', () async {
      await start();
      auth.emitRecovery(a);
      await pumpEventQueue();
      auth.emit(null);
      await pumpEventQueue();
      auth.emit(a);
      await pumpEventQueue();

      expect(repository.current, const UserSession.signedIn(a, access: none));
    });

    test('(e) another user does not inherit the recovery', () async {
      await start();
      auth.emitRecovery(a);
      await pumpEventQueue();
      auth.emit(b);
      await pumpEventQueue();

      expect(repository.current, const UserSession.signedIn(b, access: none));
    });

    test('(f) a same-user replay of A keeps the recovery of B', () async {
      await start(user: a);
      auth.emitRecovery(b);
      await pumpEventQueue();
      auth.emit(a);
      await pumpEventQueue();
      auth.emit(b);
      await pumpEventQueue();

      expect(
        repository.current,
        const UserSession.signedIn(b, access: none, recoveringPassword: true),
      );
    });
  });

  test('TC93: recovery of the current user until finished; a replay keeps '
      'it; a second finish is a no-op', () async {
    await start(user: a);

    auth.emitRecovery();
    await pumpEventQueue();
    const recovering = UserSession.signedIn(
      a,
      access: none,
      recoveringPassword: true,
    );
    expect(emitted, [recovering]);

    auth.emit(a);
    await pumpEventQueue();
    expect(repository.current, recovering);

    repository.finishPasswordRecovery();
    await pumpEventQueue();
    expect(emitted, [recovering, const UserSession.signedIn(a, access: none)]);

    repository.finishPasswordRecovery();
    await pumpEventQueue();
    expect(emitted, hasLength(2));
  });

  group('TC110: the recovery marker restores and ends the phase', () {
    const recoveringA = UserSession.signedIn(
      a,
      access: none,
      recoveringPassword: true,
    );

    test('(a) marker A, restored user A -> recovering, no write', () async {
      await start(user: a, stored: markerA);

      expect(repository.current, recoveringA);
      expect(marker.writes, 0);
    });

    test(
      '(b) marker A, restored user B -> not recovering, marker cleared',
      () async {
        await start(user: b, stored: markerA);

        expect(repository.current, const UserSession.signedIn(b, access: none));
        expect(marker.stored, isNull);
      },
    );

    test('(c) marker A, no restored user -> guest, marker cleared', () async {
      await start(stored: markerA);

      expect(repository.current, guest);
      expect(marker.stored, isNull);
    });

    test('(d) a recovery event saves the marker, finish clears it', () async {
      await start(user: a);

      auth.emitRecovery();
      await pumpEventQueue();
      expect(marker.stored, markerA);

      repository.finishPasswordRecovery();
      await pumpEventQueue();
      expect(marker.stored, isNull);
    });

    test('(e) sign-out clears the marker', () async {
      await start(user: a, stored: markerA);

      auth.emit(null);
      await pumpEventQueue();

      expect(marker.stored, isNull);
    });

    test('(f) another user clears the marker', () async {
      await start(user: a, stored: markerA);

      auth.emit(b);
      await pumpEventQueue();

      expect(repository.current, const UserSession.signedIn(b, access: none));
      expect(marker.stored, isNull);
    });

    test('(g) a guest start without a marker writes nothing', () async {
      await start();

      expect(marker.writes, 0);
    });

    test('(h) a read error with stored A and user A starts without recovery '
        'and leaves the stored marker untouched', () async {
      final errors = <Object>[];
      create(user: a, stored: markerA);
      marker.throwOnRead = true;
      repository.changes().listen(null, onError: errors.add);

      await repository.restore();
      await pumpEventQueue();

      expect(repository.current, const UserSession.signedIn(a, access: none));
      expect(marker.stored, markerA);
      expect(marker.writes, 0);
      expect(errors, isEmpty);
    });

    test(
      '(i) a read error with stored A on a guest start writes nothing',
      () async {
        create(stored: markerA);
        marker.throwOnRead = true;

        await repository.restore();

        expect(repository.current, guest);
        expect(marker.stored, markerA);
        expect(marker.writes, 0);
      },
    );
  });

  test('TC111: regression — a recovery for B during the restore fetch of C '
      'wins over the stored marker of A', () async {
    const c = AuthUser(id: 'c', email: 'c@cinema.local');
    create(user: c, stored: markerA);
    final forC = holdNextRoleFetch();

    final restoring = repository.restore();
    await pumpEventQueue();
    auth
      ..emitRecovery(b)
      ..emit(b);
    await restoring;

    expect(
      repository.current,
      const UserSession.signedIn(b, access: none, recoveringPassword: true),
    );
    expect(marker.stored, markerB);

    forC.complete(UserRole.admin);
    await pumpEventQueue();

    expect(emitted.where((session) => session.user == c), isEmpty);
  });

  group('TC112: a failed marker write is retried', () {
    test('(a) on the next publish of an equal session', () async {
      await start(user: a);
      auth.emitRecovery();
      await pumpEventQueue();
      marker.throwOnNextWrite = true;

      repository.finishPasswordRecovery();
      await pumpEventQueue();
      expect(marker.stored, markerA);

      auth.emit(a);
      await pumpEventQueue();

      expect(marker.stored, isNull);
    });

    test('(b) save then clear back-to-back ends with no marker', () async {
      await start(user: a);
      final save = marker.holdNextWrite();

      auth.emitRecovery();
      await pumpEventQueue();
      repository.finishPasswordRecovery();
      save.complete();
      await pumpEventQueue();

      expect(marker.stored, isNull);
      expect(marker.writes, 2);
    });
  });

  group('TC113: dispose is safe while work is in flight', () {
    test('(a) a role fetch completing after dispose emits nothing; finish '
        'after dispose writes nothing', () async {
      await start();
      final pending = holdRoleFetch();
      auth.emit(b);
      await pumpEventQueue();

      await repository.dispose();
      pending.complete(UserRole.admin);
      await pumpEventQueue();

      expect(emitted, isEmpty);
      expect(repository.finishPasswordRecovery, returnsNormally);
      await pumpEventQueue();
      expect(marker.writes, 0);
    });

    test('(b) a restore pending at dispose completes', () async {
      create(user: a);
      final pending = holdNextRoleFetch();
      final restoring = repository.restore();
      await pumpEventQueue();

      await repository.dispose();
      await restoring;
      pending.complete(UserRole.user);
      await pumpEventQueue();

      expect(emitted, isEmpty);
    });

    test('(c) dispose waits for a held marker write and starts no new '
        'write', () async {
      await start(user: a);
      final write = marker.holdNextWrite();
      auth.emitRecovery();
      await pumpEventQueue();

      final disposing = repository.dispose();
      write.complete();
      await disposing;

      expect(marker.stored, markerA);
      expect(marker.writes, 1);

      repository.finishPasswordRecovery();
      await pumpEventQueue();
      expect(marker.writes, 1);
    });
  });

  test('TC117: regression — a recovery event during the marker read is not '
      'overwritten by the read result', () async {
    create();
    final read = marker.holdRead();

    final restoring = repository.restore();
    await pumpEventQueue();
    auth
      ..emitRecovery(a)
      ..emit(a);
    await pumpEventQueue();
    read.complete();
    await restoring;

    expect(
      repository.current,
      const UserSession.signedIn(a, access: none, recoveringPassword: true),
    );
    expect(marker.stored, markerA);

    repository.finishPasswordRecovery();
    await pumpEventQueue();

    expect(marker.stored, isNull);
  });

  test('TC124: an expired marker of the restored user signs out and is '
      'never a normal login', () async {
    create(
      user: a,
      stored: markerOfA(age: const Duration(minutes: 6)),
    );

    await repository.restore();
    await pumpEventQueue();

    expect(repository.current, guest);
    expect(auth.signOutCalls, 1);
    expect(marker.stored, isNull);
    expect(
      emitted.where(
        (session) => session.user == a && !session.recoveringPassword,
      ),
      isEmpty,
    );
  });

  group('TC125: marker TTL edge cases on start', () {
    test('(a) a 4 minutes old marker restores the phase', () async {
      await start(
        user: a,
        stored: markerOfA(age: const Duration(minutes: 4)),
      );

      expect(
        repository.current,
        const UserSession.signedIn(a, access: none, recoveringPassword: true),
      );
      expect(auth.signOutCalls, 0);
    });

    test('(b) an expired marker of another user is only cleared', () async {
      await start(
        user: b,
        stored: markerOfA(age: const Duration(minutes: 6)),
      );

      expect(repository.current, const UserSession.signedIn(b, access: none));
      expect(auth.signOutCalls, 0);
      expect(marker.stored, isNull);
    });

    test('(c) a failed sign-out keeps the phase and the marker', () async {
      final expired = markerOfA(age: const Duration(minutes: 6));
      create(user: a, stored: expired);
      auth.throwOnSignOut = true;

      await repository.restore();

      expect(
        repository.current,
        const UserSession.signedIn(a, access: none, recoveringPassword: true),
      );
      expect(auth.signOutCalls, 1);
      expect(marker.stored, expired);
      expect(marker.writes, 0);
    });

    test('(d) a user switch during the sign-out is kept', () async {
      create(
        user: a,
        stored: markerOfA(age: const Duration(minutes: 6)),
      );
      final signOut = auth.holdSignOut();

      final restoring = repository.restore();
      await pumpEventQueue();
      expect(auth.signOutCalls, 1);

      auth.emit(b);
      await pumpEventQueue();
      expect(repository.current, const UserSession.signedIn(b, access: none));
      final emittedBeforeRelease = emitted.length;

      auth.throwOnSignOut = true;
      signOut.complete();
      await restoring;
      await pumpEventQueue();

      expect(repository.current, const UserSession.signedIn(b, access: none));
      expect(emitted, hasLength(emittedBeforeRelease));
    });
  });

  test('TC126: every recovery event restarts the marker time, a reload keeps '
      'it', () async {
    await start(user: a);

    auth.emitRecovery();
    await pumpEventQueue();
    expect(marker.stored, markerA);

    final later = now.add(const Duration(minutes: 1));
    clock.current = later;
    auth.emitRecovery();
    await pumpEventQueue();
    final restarted = RecoveryMarker(
      userId: 'a',
      tabId: 'tab-1',
      startedAt: later,
    );
    expect(marker.stored, restarted);

    create(user: a, stored: restarted);
    clock.current = now.add(const Duration(minutes: 2));
    await repository.restore();

    expect(repository.current.recoveringPassword, isTrue);
    expect(marker.stored, restarted);
    expect(marker.writes, 0);
  });

  const sessionA = UserSession.signedIn(a, access: none);

  group('TC127: restore with a recovery marker of this or another tab', () {
    test('(a) own marker A + user A -> recovering', () async {
      await start(user: a, stored: markerA);

      expect(
        repository.current,
        const UserSession.signedIn(a, access: none, recoveringPassword: true),
      );
    });

    test('(b) foreign marker A + user A, not shown -> masked guest, no '
        'sign-out, no write', () async {
      await start(user: a, stored: foreignA);

      expect(repository.current, guest);
      expect(auth.signOutCalls, 0);
      expect(marker.writes, 0);
    });

    test('(c) an expired foreign marker masks too and never signs '
        'out', () async {
      final expired = RecoveryMarker(
        userId: 'a',
        tabId: 'tab-2',
        startedAt: now.subtract(const Duration(minutes: 6)),
      );

      await start(user: a, stored: expired);

      expect(repository.current, guest);
      expect(auth.signOutCalls, 0);
    });

    test('(d) a tab that showed A keeps A and marks the marker '
        'kept', () async {
      await start(user: a, stored: foreignA, shownUserId: 'a');

      expect(repository.current, sessionA);
      expect(marker.stored, foreignA.copyWith(kept: true));
    });
  });

  test('TC128: regression — a guest tab never publishes the user of a '
      'recovery that started in another tab', () async {
    await start();

    marker.emitChange(foreignPending);
    await pumpEventQueue();
    auth.emit(a);
    await pumpEventQueue();

    expect(emitted.where((session) => session.isSignedIn), isEmpty);
    expect(repository.current, guest);
  });

  group('TC129: a shown user stays when a foreign marker appears', () {
    test('(a) marker for the shown user -> no emission, kept', () async {
      await start(user: a);

      marker.emitChange(foreignA);
      await pumpEventQueue();

      expect(emitted, isEmpty);
      expect(repository.current, sessionA);
      expect(marker.stored, foreignA.copyWith(kept: true));
    });

    test('(b) marker for another user -> no emission, no write', () async {
      await start(user: a);

      marker.emitChange(foreignB);
      await pumpEventQueue();

      expect(emitted, isEmpty);
      expect(marker.writes, 0);
    });
  });

  test('TC130: sign-in in a masked tab shows the user, also after a '
      'reload', () async {
    await start(user: a, stored: foreignA);

    await repository.markSignedInHere();
    await pumpEventQueue();

    expect(emitted, [sessionA]);
    expect(marker.shownUserId, 'a');
    final kept = foreignA.copyWith(kept: true);
    expect(marker.stored, kept);

    await start(user: a, stored: kept, shownUserId: 'a');

    expect(repository.current, sessionA);
  });

  test('TC131: the mask is sticky until the auth user changes', () async {
    await start(user: a, stored: foreignA);

    marker.emitChange(null);
    await pumpEventQueue();
    expect(emitted, isEmpty);

    auth.emit(null);
    await pumpEventQueue();
    expect(repository.current, guest);

    auth.emit(a);
    await pumpEventQueue();
    expect(repository.current, sessionA);
  });

  test('TC132: the newest link wins — the old owner becomes a masked guest '
      'without writing', () async {
    await start(user: a);
    final moved = <void>[];
    repository.recoveryMovedAway().listen(moved.add);
    auth.emitRecovery();
    await pumpEventQueue();
    expect(marker.stored, markerA);
    final writes = marker.writes;

    marker.emitChange(
      RecoveryMarker(userId: 'a', tabId: 'tab-3', startedAt: now),
    );
    await pumpEventQueue();

    expect(emitted.last, guest);
    expect(repository.current, guest);
    expect(moved, hasLength(1));
    expect(marker.writes, writes);

    repository.finishPasswordRecovery();
    auth.emit(null);
    await pumpEventQueue();

    expect(marker.writes, writes);
  });

  group('TC133: cancel signs out only when no tab keeps the user', () {
    test('(a) not kept -> sign-out', () async {
      await start(user: a);
      auth.emitRecovery();
      await pumpEventQueue();

      await repository.cancelPasswordRecovery();

      expect(auth.signOutCalls, 1);
    });

    test('(b) kept by another tab -> phase ends without sign-out', () async {
      await start(user: a);
      auth.emitRecovery();
      await pumpEventQueue();
      marker.emitChange(markerA.copyWith(kept: true));
      await pumpEventQueue();

      await repository.cancelPasswordRecovery();
      await pumpEventQueue();

      expect(auth.signOutCalls, 0);
      expect(repository.current, sessionA);
      expect(marker.stored, isNull);
    });
  });

  group('TC146: regression — kept survives the pending-to-full hand-off', () {
    test('(a) kept stored on the pending marker before restore', () async {
      await startLaunching(stored: ownPending.copyWith(kept: true));

      expect(marker.stored, markerA.copyWith(kept: true));

      await repository.cancelPasswordRecovery();

      expect(auth.signOutCalls, 0);
    });

    test('(b) kept arriving as a change before the recovery event', () async {
      await startLaunching(
        stored: ownPending,
        beforeRecovery: () =>
            marker.emitChange(ownPending.copyWith(kept: true)),
      );

      await repository.cancelPasswordRecovery();

      expect(auth.signOutCalls, 0);
    });
  });

  test('TC134: an expired own kept marker ends the phase without '
      'sign-out', () async {
    await start(
      user: a,
      stored: markerOfA(age: const Duration(minutes: 6), kept: true),
    );

    expect(auth.signOutCalls, 0);
    expect(marker.stored, isNull);
    expect(repository.current, sessionA);
  });

  group('TC151: a link that fails does not take the recovery over', () {
    test('(a) the owner ignores a foreign pending marker', () async {
      await start(user: a);
      auth.emitRecovery();
      await pumpEventQueue();
      final movedAway = <void>[];
      repository.recoveryMovedAway().listen(movedAway.add);
      final writes = marker.writes;

      marker.emitChange(foreignPending);
      await pumpEventQueue();

      expect(movedAway, isEmpty);
      expect(repository.recoveryMovedAwayPending, isFalse);
      expect(
        repository.current,
        const UserSession.signedIn(a, access: none, recoveringPassword: true),
      );
      expect(marker.writes, writes);

      marker.emitChange(null);
      await pumpEventQueue();

      expect(marker.stored, markerA);
    });

    test('(b) the launching tab clears its pending marker when no recovery '
        'event came, without sign-out', () async {
      await startLaunching(stored: ownPending, recovers: false);

      expect(marker.stored, isNull);
      expect(auth.signOutCalls, 0);
      expect(repository.current, sessionA);
    });
  });

  group('TC135: the pending marker of this tab', () {
    test('(a) a recovery event fills in the user', () async {
      await start(user: a, stored: ownPending);

      auth.emitRecovery(a);
      await pumpEventQueue();

      expect(marker.stored, markerA);
    });

    test('(b) no auth user after restore clears it', () async {
      await start(stored: ownPending);

      expect(marker.stored, isNull);
    });

    test('(c) the owner re-writes a cleared marker', () async {
      await start(user: a);
      auth.emitRecovery();
      await pumpEventQueue();

      marker.emitChange(null);
      await pumpEventQueue();

      expect(marker.stored, markerA);
    });
  });

  group('TC136: stale foreign markers are cleared on start', () {
    test('(a) no user -> cleared', () async {
      await start(stored: foreignA);

      expect(marker.stored, isNull);
    });

    test('(b) another user -> cleared', () async {
      await start(user: b, stored: foreignA);

      expect(marker.stored, isNull);
    });

    test('(c) a pending marker stays and masks', () async {
      await start(user: a, stored: foreignPending);

      expect(marker.stored, foreignPending);
      expect(repository.current, guest);
    });
  });

  test('TC137: a marker change during the held read wins over the read '
      'result', () async {
    create(user: a);
    final read = marker.holdRead();

    final restoring = repository.restore();
    await pumpEventQueue();
    marker.emitChange(foreignA);
    await pumpEventQueue();
    marker.stored = null;
    read.complete();
    await restoring;

    expect(repository.current, guest);
  });

  group('TC145: a non-owner never erases a foreign marker', () {
    test('(a) read error with a stored foreign marker', () async {
      create(user: a, stored: foreignA);
      marker.throwOnRead = true;

      await repository.restore();
      await pumpEventQueue();

      expect(marker.stored, foreignA);
      expect(marker.writes, 0);
    });

    test('(b) sign-out at runtime keeps the foreign marker', () async {
      await start(user: a, stored: foreignA);

      auth.emit(null);
      await pumpEventQueue();

      expect(marker.stored, foreignA);
      expect(marker.writes, 0);
    });

    test('(c) a failing shown-user read does not throw', () async {
      create(user: a, stored: foreignA);
      marker.throwOnShownRead = true;

      await expectLater(repository.restore(), completes);

      expect(repository.current, guest);
    });
  });
}
