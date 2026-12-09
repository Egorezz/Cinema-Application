import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';

class SendPasswordReset {
  const SendPasswordReset({required this._repository});

  final AuthRepository _repository;

  Future<String> call({required String email, String? returnTo}) async {
    final normalizedEmail = email.trim();
    await _repository.sendPasswordReset(
      email: normalizedEmail,
      returnTo: returnTo,
    );
    return normalizedEmail;
  }
}
