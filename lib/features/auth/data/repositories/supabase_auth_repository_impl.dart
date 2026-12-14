import 'package:cinema_app/core/router/return_path.dart';
import 'package:cinema_app/features/auth/data/mappers/auth_failure_mapper.dart';
import 'package:cinema_app/features/auth/data/mappers/auth_user_mapper.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseAuthRepositoryImpl implements AuthRepository {
  SupabaseAuthRepositoryImpl(
    this._auth, {
    required this._passwordResetRedirectUrl,
  });

  final sb.GoTrueClient _auth;
  final String _passwordResetRedirectUrl;

  @override
  AuthUser? get currentUser => _auth.currentUser?.toEntity();

  @override
  Stream<AuthUser?> authStateChanges() => _auth.onAuthStateChange
      .map((state) => state.session?.user.toEntity())
      .distinct();

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signUp(email: email, password: password);
      if (response.session != null) return SignUpOutcome.signedIn;
      if (response.user?.identities?.isEmpty ?? false) {
        throw const UserAlreadyExistsFailure();
      }
      return SignUpOutcome.confirmationRequired;
    } on Object catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null) throw const sb.AuthException('No user in response');
      return user.toEntity();
    } on Object catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on Object catch (e) {
      if (_auth.currentSession == null) return;
      throw _toFailure(e);
    }
  }

  @override
  Stream<AuthUser> passwordRecoveryRequests() =>
      _auth.onAuthStateChange.expand((state) {
        final user = state.session?.user;
        return [
          if (state.event == sb.AuthChangeEvent.passwordRecovery &&
              !state.fromBroadcast &&
              user != null)
            user.toEntity(),
        ];
      });

  @override
  Future<void> sendPasswordReset({
    required String email,
    String? returnTo,
  }) async {
    try {
      await _auth.resetPasswordForEmail(
        email,
        redirectTo: _resetRedirect(returnTo),
      );
    } on Object catch (e) {
      throw _toFailure(e);
    }
  }

  String _resetRedirect(String? returnTo) {
    final redirect = Uri.parse(_passwordResetRedirectUrl);
    final target = redirect.path.withReturnTo(returnTo);
    return redirect.resolve(target).toString();
  }

  @override
  Future<void> updatePassword({required String password}) async {
    try {
      await _auth.updateUser(sb.UserAttributes(password: password));
    } on Object catch (e) {
      throw _toFailure(e);
    }
  }

  @override
  Future<void> signOutEverywhere() async {
    try {
      await _auth.signOut(scope: sb.SignOutScope.global);
    } on Object catch (e) {
      throw _toFailure(e);
    }
  }

  AuthFailure _toFailure(Object error) => switch (error) {
    AuthFailure() => error,
    sb.AuthException() => error.toFailure(),
    _ => const UnknownAuthFailure(),
  };
}
