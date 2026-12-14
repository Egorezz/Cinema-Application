import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';

class AcknowledgeRecoveryMovedAway {
  const AcknowledgeRecoveryMovedAway({required this._repository});

  final SessionRepository _repository;

  void call() => _repository.acknowledgeRecoveryMovedAway();
}
