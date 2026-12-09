import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';

class GetCurrentUser {
  const GetCurrentUser({required this._repository});

  final AuthRepository _repository;

  AuthUser? call() => _repository.currentUser;
}
