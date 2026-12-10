import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_in.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

class _MockSessionRepository extends Mock implements SessionRepository;

void main() {
  const user = AuthUser(id: 'u1', email: 'a@b.c');

  late _MockAuthRepository repository;
  late _MockSessionRepository session;
  late SignIn signIn;

  setUp(() {
    repository = _MockAuthRepository();
    session = _MockSessionRepository();
    signIn = SignIn(repository: repository, session: session);
    when(() => session.markSignedInHere()).thenAnswer((_) async {});
  });

  test('TC1: trims the email, keeps the password and propagates '
      'failures', () async {
    when(() => repository.signIn(email: 'a@b.c', password: ' p '))
        .thenAnswer((_) async => user);

    expect(await signIn(email: '  a@b.c ', password: ' p '), user);
    verify(() => repository.signIn(email: 'a@b.c', password: ' p ')).called(1);

    when(
      () => repository.signIn(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => throw const InvalidCredentialsFailure());

    await expectLater(
      signIn(email: 'a@b.c', password: 'p'),
      throwsA(isA<InvalidCredentialsFailure>()),
    );
  });

  test('TC138: marks the session as signed in here once after a success, '
      'never after a failure', () async {
    when(() => repository.signIn(email: 'a@b.c', password: 'p'))
        .thenAnswer((_) async => user);

    await signIn(email: 'a@b.c', password: 'p');

    verify(() => session.markSignedInHere()).called(1);

    when(() => repository.signIn(email: 'a@b.c', password: 'p'))
        .thenAnswer((_) async => throw const InvalidCredentialsFailure());

    await expectLater(
      signIn(email: 'a@b.c', password: 'p'),
      throwsA(isA<InvalidCredentialsFailure>()),
    );
    verifyNever(() => session.markSignedInHere());
  });
}
