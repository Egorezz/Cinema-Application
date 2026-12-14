import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';

class GetRecoveryMovedAwayPending {
  const GetRecoveryMovedAwayPending({required this._repository});

  final SessionRepository _repository;

  bool call() => _repository.recoveryMovedAwayPending;
}
