import 'dart:async';

import 'package:cinema_app/features/auth/data/repositories/session_repository_impl.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/user_access.dart';
import 'package:cinema_app/features/auth/domain/entities/user_role.dart';
import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/usecases/resolve_user_access.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_password_recovery.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';

void main() {
  const a = AuthUser(id: 'a', email: 'a@cinema.local');
  const b = AuthUser(id: 'b', email: 'b@cinema.local');
  const admin = UserAccess(canOpenAdmin: true);
  const none = UserAccess.none();
  const guest = UserSession.guest();

  late FakeAuthRepository auth;
  late FakeUserRoleRepository roles;
  late SessionRepositoryImpl repository;
  late List<UserSession> emitted;

  void create({AuthUser? user, UserRole role = UserRole.user}) {
    auth = FakeAuthRepository(user: user);
    roles = FakeUserRoleRepository(role: role);
    repository = SessionRepositoryImpl(
      authRepository: auth,
      resolveUserAccess: ResolveUserAccess(repository: roles),
      watchPasswordRecovery: WatchPasswordRecovery(
        repository: auth,
        launchUri: Uri.parse('http://localhost:3000/reset-password?code=x'),
      ),
    );
    emitted = [];
    repository.changes().listen(emitted.add, onError: (Object _) {});
    addTearDown(repository.dispose);
  }

  Future<void> start({AuthUser? user, UserRole role = UserRole.user}) async {
    create(user: user, role: role);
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
        launchUri: Uri.parse('http://localhost:3000/'),
      ),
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
        launchUri: Uri.parse('http://localhost:3000/reset-password?code=x'),
      ),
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
}
