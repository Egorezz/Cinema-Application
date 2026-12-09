import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';

class GetCurrentSession {
  const GetCurrentSession({required this._repository});

  final SessionRepository _repository;

  UserSession call() => _repository.current;
}
