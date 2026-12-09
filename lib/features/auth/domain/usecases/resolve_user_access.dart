import 'dart:async';
import 'dart:developer';

import 'package:cinema_app/features/auth/domain/entities/user_access.dart';
import 'package:cinema_app/features/auth/domain/repositories/user_role_repository.dart';

class ResolveUserAccess {
  const ResolveUserAccess({
    required this._repository,
    this._timeout = const Duration(seconds: 5),
  });

  final UserRoleRepository _repository;
  final Duration _timeout;

  Future<UserAccess> call() async {
    try {
      return UserAccess.forRole(
        await _repository.currentRole().timeout(_timeout),
      );
    } on Object catch (error, stackTrace) {
      log(
        'user role fetch failed',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      );
      return const UserAccess.none();
    }
  }
}
