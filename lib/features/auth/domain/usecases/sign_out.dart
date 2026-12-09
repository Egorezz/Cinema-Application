import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';

class SignOut {
  const SignOut({required this._repository});

  final AuthRepository _repository;

  Future<void> call() => _repository.signOut();
}
