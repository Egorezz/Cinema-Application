import 'dart:async';

import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/repositories/admin_access_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AuthUser? user}) : _currentUser = user;

  final _changes = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;

  @override
  AuthUser? get currentUser => _currentUser;

  void emit(AuthUser? user) {
    _currentUser = user;
    _changes.add(user);
  }

  @override
  Stream<AuthUser?> authStateChanges() => _changes.stream;

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  }) async => SignUpOutcome.confirmationRequired;

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final user = AuthUser(id: 'fake', email: email);
    emit(user);
    return user;
  }

  @override
  Future<void> signOut() async => emit(null);
}

class FakeAdminAccessRepository implements AdminAccessRepository {
  FakeAdminAccessRepository({this._isAdmin = false});

  final bool _isAdmin;

  @override
  Future<bool> isAdmin() async => _isAdmin;
}

AppDependencies fakeDependencies({
  AuthRepository? authRepository,
  bool isAdmin = false,
}) => AppDependencies(
  authRepository: authRepository ?? FakeAuthRepository(),
  adminAccessRepository: FakeAdminAccessRepository(isAdmin: isAdmin),
);
