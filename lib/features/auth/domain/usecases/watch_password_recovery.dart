import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/recovery_launch.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';

class WatchPasswordRecovery {
  const WatchPasswordRecovery({
    required this._repository,
    required this._launch,
  });

  final AuthRepository _repository;
  final RecoveryLaunch _launch;

  Stream<AuthUser> call() {
    if (!_launch.isRecoveryLink) return const Stream.empty();
    return _repository.passwordRecoveryRequests();
  }
}
