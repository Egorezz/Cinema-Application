import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';

class FinishPasswordRecovery {
  const FinishPasswordRecovery({required this._repository});

  final SessionRepository _repository;

  void call() => _repository.finishPasswordRecovery();
}
