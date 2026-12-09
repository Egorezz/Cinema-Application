import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';

class WatchAuthUser {
  const WatchAuthUser({required this._repository});

  final AuthRepository _repository;

  Stream<AuthUser?> call() => _repository.authStateChanges();
}
