import 'dart:async';

import 'package:cinema_app/features/auth/domain/entities/user_access.dart';
import 'package:cinema_app/features/auth/domain/entities/user_role.dart';
import 'package:cinema_app/features/auth/domain/usecases/resolve_user_access.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';

void main() {
  test('TC70: admin opens admin, user and a failed fetch do not', () async {
    final repository = FakeUserRoleRepository(role: UserRole.admin);
    final resolve = ResolveUserAccess(repository: repository);

    expect(await resolve(), const UserAccess(canOpenAdmin: true));

    repository.role = UserRole.user;
    expect(await resolve(), const UserAccess.none());

    repository.error = Exception('rpc failed');
    expect(await resolve(), const UserAccess.none());
  });

  test(
    'TC118: a hanging role fetch gives no access after the timeout',
    () async {
      final repository = FakeUserRoleRepository(
        role: UserRole.admin,
        pending: Completer<UserRole>(),
      );
      final resolve = ResolveUserAccess(
        repository: repository,
        timeout: const Duration(milliseconds: 10),
      );

      expect(await resolve(), const UserAccess.none());
    },
  );
}
