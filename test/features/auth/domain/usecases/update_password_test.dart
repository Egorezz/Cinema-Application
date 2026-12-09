import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/update_password.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  late _MockAuthRepository repository;
  late UpdatePassword updatePassword;

  setUp(() {
    repository = _MockAuthRepository();
    updatePassword = UpdatePassword(repository: repository);
  });

  void stubUpdate() =>
      when(() => repository.updatePassword(password: any(named: 'password')))
          .thenAnswer((_) async {});

  test('TC4: updates the password, then signs out everywhere', () async {
    stubUpdate();
    when(() => repository.signOutEverywhere()).thenAnswer((_) async {});

    await updatePassword(password: 'n');

    verifyInOrder([
      () => repository.updatePassword(password: 'n'),
      () => repository.signOutEverywhere(),
    ]);
  });

  test('TC5: completes when the global sign-out fails', () async {
    stubUpdate();
    when(() => repository.signOutEverywhere())
        .thenThrow(const AuthNetworkFailure());

    await expectLater(updatePassword(password: 'n'), completes);
  });

  test('TC6: an update failure propagates without signing out', () async {
    when(() => repository.updatePassword(password: any(named: 'password')))
        .thenThrow(const WeakPasswordFailure());

    await expectLater(
      updatePassword(password: 'n'),
      throwsA(isA<WeakPasswordFailure>()),
    );
    verifyNever(() => repository.signOutEverywhere());
  });
}
