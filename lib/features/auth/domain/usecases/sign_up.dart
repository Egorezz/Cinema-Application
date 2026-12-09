import 'package:cinema_app/features/auth/domain/entities/sign_up_result.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';

class SignUp {
  const SignUp({required this._repository});

  final AuthRepository _repository;

  Future<SignUpResult> call({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim();
    final outcome = await _repository.signUp(
      email: normalizedEmail,
      password: password,
    );
    return SignUpResult(outcome: outcome, email: normalizedEmail);
  }
}
