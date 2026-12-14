import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/recovery_launch.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_password_recovery.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  const user = AuthUser(id: 'u1', email: 'u1@cinema.local');

  late _MockAuthRepository repository;

  setUp(() {
    repository = _MockAuthRepository();
    when(() => repository.passwordRecoveryRequests())
        .thenAnswer((_) => Stream.value(user));
  });

  WatchPasswordRecovery watchFrom(String launch) => WatchPasswordRecovery(
    repository: repository,
    launch: RecoveryLaunch(Uri.parse(launch)),
  );

  group('TC7: recovery events only in the tab opened from the link', () {
    test('forwards events on /reset-password with a code', () async {
      final events = await watchFrom(
        'http://localhost:3000/reset-password?code=x',
      )().toList();

      expect(events, [user]);
    });

    for (final launch in const [
      'http://localhost:3000/reset-password',
      'http://localhost:3000/?code=x',
    ]) {
      test('emits nothing for $launch', () async {
        expect(await watchFrom(launch)().toList(), isEmpty);
        verifyNever(() => repository.passwordRecoveryRequests());
      });
    }
  });
}
