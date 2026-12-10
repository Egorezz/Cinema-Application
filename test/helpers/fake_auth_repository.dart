import 'dart:async';

import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/entities/user_role.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/user_role_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AuthUser? user}) : _currentUser = user;

  final _changes = StreamController<AuthUser?>.broadcast();
  final _recoveries = StreamController<AuthUser>.broadcast();
  AuthUser? _currentUser;
  String? lastResetEmail;
  String? lastResetReturnTo;
  String? lastNewPassword;

  int authStateChangesCalls = 0;
  int recoveryRequestsCalls = 0;

  bool get hasAuthListener => _changes.hasListener;

  @override
  AuthUser? get currentUser => _currentUser;

  void emit(AuthUser? user) {
    _currentUser = user;
    _changes.add(user);
  }

  void emitAuthError(Object error) => _changes.addError(error);

  @override
  Stream<AuthUser?> authStateChanges() {
    authStateChangesCalls++;
    return _changes.stream;
  }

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

  int signOutCalls = 0;
  bool throwOnSignOut = false;
  Completer<void>? _signOutHold;

  Completer<void> holdSignOut() => _signOutHold = Completer<void>();

  @override
  Future<void> signOut() async {
    signOutCalls++;
    final hold = _signOutHold;
    _signOutHold = null;
    if (hold != null) await hold.future;
    if (throwOnSignOut) throw StateError('sign-out failed');
    emit(null);
  }

  void emitRecovery([AuthUser? user]) {
    final recovering = user ?? _currentUser;
    if (recovering == null) return;
    _recoveries.add(recovering);
  }

  @override
  Stream<AuthUser> passwordRecoveryRequests() {
    recoveryRequestsCalls++;
    return _recoveries.stream;
  }

  @override
  Future<void> sendPasswordReset({
    required String email,
    String? returnTo,
  }) async {
    lastResetEmail = email;
    lastResetReturnTo = returnTo;
  }

  @override
  Future<void> updatePassword({required String password}) async {
    lastNewPassword = password;
  }

  @override
  Future<void> signOutEverywhere() async => emit(null);
}

class FakeUserRoleRepository implements UserRoleRepository {
  FakeUserRoleRepository({this.role = UserRole.user, this.error, this.pending});

  UserRole role;
  Exception? error;
  Completer<UserRole>? pending;
  int calls = 0;
  final _queued = <Completer<UserRole>>[];

  Completer<UserRole> holdNext() {
    final hold = Completer<UserRole>();
    _queued.add(hold);
    return hold;
  }

  @override
  Future<UserRole> currentRole() async {
    calls++;
    if (_queued.isNotEmpty) return await _queued.removeAt(0).future;
    final hold = pending;
    if (hold != null) return await hold.future;
    final failure = error;
    if (failure != null) throw failure;
    return role;
  }
}
