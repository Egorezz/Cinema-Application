import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_result.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';

class SignUp {
  const SignUp({required this._repository, required this._session});

  final AuthRepository _repository;
  final SessionRepository _session;

  Future<SignUpResult> call({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim();
    final outcome = await _repository.signUp(
      email: normalizedEmail,
      password: password,
    );
    if (outcome == SignUpOutcome.signedIn) await _session.markSignedInHere();
    return SignUpResult(outcome: outcome, email: normalizedEmail);
  }
}
