import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_result.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_up.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

class _MockSessionRepository extends Mock implements SessionRepository;

void main() {
  late _MockAuthRepository repository;
  late _MockSessionRepository session;
  late SignUp signUp;

  setUp(() {
    repository = _MockAuthRepository();
    session = _MockSessionRepository();
    signUp = SignUp(repository: repository, session: session);
    when(() => session.markSignedInHere()).thenAnswer((_) async {});
  });

  test('TC2: signs up with the trimmed email and returns it with the '
      'outcome', () async {
    when(() => repository.signUp(email: 'a@b.c', password: 'secret1'))
        .thenAnswer((_) async => SignUpOutcome.confirmationRequired);

    final result = await signUp(email: ' a@b.c ', password: 'secret1');

    expect(
      result,
      const SignUpResult(
        outcome: SignUpOutcome.confirmationRequired,
        email: 'a@b.c',
      ),
    );
    verify(() => repository.signUp(email: 'a@b.c', password: 'secret1'))
        .called(1);
    verifyNever(() => session.markSignedInHere());
  });

  test('TC150: marks this tab as signed in when sign-up signs in', () async {
    when(() => repository.signUp(email: 'a@b.c', password: 'secret1'))
        .thenAnswer((_) async => SignUpOutcome.signedIn);

    await signUp(email: 'a@b.c', password: 'secret1');

    verify(() => session.markSignedInHere()).called(1);
  });
}
