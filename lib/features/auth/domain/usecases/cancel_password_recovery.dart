import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';

class CancelPasswordRecovery {
  const CancelPasswordRecovery({required this._session});

  final SessionRepository _session;

  Future<void> call() => _session.cancelPasswordRecovery();
}
