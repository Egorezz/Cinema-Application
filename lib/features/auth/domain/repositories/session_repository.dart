import 'package:cinema_app/features/auth/domain/entities/user_session.dart';

abstract interface class SessionRepository {
  UserSession get current;

  Stream<UserSession> changes();

  Future<void> restore();

  void finishPasswordRecovery();
}
