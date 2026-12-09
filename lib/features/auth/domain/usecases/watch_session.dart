import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';

class WatchSession {
  const WatchSession({required this._repository});

  final SessionRepository _repository;

  Stream<UserSession> call() => _repository.changes();
}
