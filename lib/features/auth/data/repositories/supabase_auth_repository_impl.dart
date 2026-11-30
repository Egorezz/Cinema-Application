import 'package:cinema_app/features/auth/data/mappers/auth_failure_mapper.dart';
import 'package:cinema_app/features/auth/data/mappers/auth_user_mapper.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseAuthRepositoryImpl implements AuthRepository {
  SupabaseAuthRepositoryImpl(this._auth);

  final sb.GoTrueClient _auth;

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
      throw mapAuthError(e);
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
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on Object catch (e) {
      if (_auth.currentSession == null) return;
      throw mapAuthError(e);
    }
  }
}
