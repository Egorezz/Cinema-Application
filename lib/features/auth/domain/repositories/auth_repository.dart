import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';

abstract interface class AuthRepository {
  AuthUser? get currentUser;

  Stream<AuthUser?> authStateChanges();

  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  });

  Future<AuthUser> signIn({required String email, required String password});

  Future<void> signOut();

  Stream<AuthUser> passwordRecoveryRequests();

  Future<void> sendPasswordReset({required String email, String? returnTo});

  Future<void> updatePassword({required String password});

  Future<void> signOutEverywhere();
}
