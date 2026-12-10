import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';

class WatchRecoveryMovedAway {
  const WatchRecoveryMovedAway({required this._repository});

  final SessionRepository _repository;

  Stream<void> call() => _repository.recoveryMovedAway();
}
