import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';

class SignIn {
  const SignIn({required this._repository, required this._session});

  final AuthRepository _repository;
  final SessionRepository _session;

  Future<AuthUser> call({
    required String email,
    required String password,
  }) async {
    final user = await _repository.signIn(
      email: email.trim(),
      password: password,
    );
    await _session.markSignedInHere();
    return user;
  }
}
