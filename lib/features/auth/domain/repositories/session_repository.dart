import 'package:cinema_app/features/auth/domain/entities/user_session.dart';

abstract interface class SessionRepository {
  UserSession get current;

  Stream<UserSession> changes();

  Stream<void> recoveryMovedAway();

  bool get recoveryMovedAwayPending;

  void acknowledgeRecoveryMovedAway();

  Future<void> restore();

  void finishPasswordRecovery();

  Future<void> cancelPasswordRecovery();

  Future<void> markSignedInHere();
}
