import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> authStateChanges() => const Stream.empty();

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  }) async => SignUpOutcome.confirmationRequired;

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async => AuthUser(id: 'fake', email: email);

  @override
  Future<void> signOut() async {}
}

AppDependencies fakeDependencies() =>
    AppDependencies(authRepository: FakeAuthRepository());
