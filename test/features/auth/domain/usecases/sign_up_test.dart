import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_result.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_up.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  test('TC2: signs up with the trimmed email and returns it with the '
      'outcome', () async {
    final repository = _MockAuthRepository();
    when(() => repository.signUp(email: 'a@b.c', password: 'secret1'))
        .thenAnswer((_) async => SignUpOutcome.confirmationRequired);

    final result = await SignUp(repository: repository)(
      email: ' a@b.c ',
      password: 'secret1',
    );

    expect(
      result,
      const SignUpResult(
        outcome: SignUpOutcome.confirmationRequired,
        email: 'a@b.c',
      ),
    );
    verify(() => repository.signUp(email: 'a@b.c', password: 'secret1'))
        .called(1);
  });
}
