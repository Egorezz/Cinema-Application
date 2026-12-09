import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_password_recovery.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  late _MockAuthRepository repository;

  setUp(() {
    repository = _MockAuthRepository();
    when(() => repository.passwordRecoveryRequests())
        .thenAnswer((_) => Stream<void>.value(null));
  });

  WatchPasswordRecovery watchFrom(String launch) => WatchPasswordRecovery(
    repository: repository,
    launchUri: Uri.parse(launch),
  );

  group('TC7: recovery events only in the tab opened from the link', () {
    test('forwards events on /reset-password with a code', () async {
      final events = await watchFrom(
        'http://localhost:3000/reset-password?code=x',
      )().toList();

      expect(events, hasLength(1));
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
