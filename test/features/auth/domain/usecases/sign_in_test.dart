import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_in.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  const user = AuthUser(id: 'u1', email: 'a@b.c');

  test('TC1: trims the email, keeps the password and propagates '
      'failures', () async {
    final repository = _MockAuthRepository();
    final signIn = SignIn(repository: repository);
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
}
