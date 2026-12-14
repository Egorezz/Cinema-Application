import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/cancel_password_recovery.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSessionRepository extends Mock implements SessionRepository;

void main() {
  test('TC138: delegates to the session repository', () async {
    final session = _MockSessionRepository();
    when(session.cancelPasswordRecovery).thenAnswer((_) async {});

    await CancelPasswordRecovery(session: session)();

    verify(session.cancelPasswordRecovery).called(1);
  });
}
