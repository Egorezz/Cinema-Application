import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_result.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_up.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_cubit.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSignUp extends Mock implements SignUp;

void main() {
  const email = 'new@cinema.local';
  const submitting = RegisterState(status: AuthFormStatus.submitting);

  late _MockSignUp signUp;

  setUp(() => signUp = _MockSignUp());

  void stubSignUp(Future<SignUpResult> Function() answer) {
    when(
      () => signUp(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) => answer());
  }

  RegisterCubit buildCubit() => RegisterCubit(signUp: signUp);

  group('TC11: RegisterCubit over SignUp', () {
    blocTest<RegisterCubit, RegisterState>(
      'TC7: confirmationRequired emits success with the outcome and the '
      'email from the result',
      setUp: () => stubSignUp(
        () async => const SignUpResult(
          outcome: SignUpOutcome.confirmationRequired,
          email: email,
        ),
      ),
      build: buildCubit,
      act: (cubit) => cubit.submit(email: ' $email ', password: 'secret1'),
      expect: () => const [
        submitting,
        RegisterState(
          status: AuthFormStatus.success,
          outcome: SignUpOutcome.confirmationRequired,
          email: email,
        ),
      ],
      verify: (_) =>
          verify(() => signUp(email: ' $email ', password: 'secret1'))
              .called(1),
    );

    blocTest<RegisterCubit, RegisterState>(
      'TC28: signedIn emits success with the outcome and email',
      setUp: () => stubSignUp(
        () async =>
            const SignUpResult(outcome: SignUpOutcome.signedIn, email: email),
      ),
      build: buildCubit,
      act: (cubit) => cubit.submit(email: email, password: 'secret1'),
      expect: () => const [
        submitting,
        RegisterState(
          status: AuthFormStatus.success,
          outcome: SignUpOutcome.signedIn,
          email: email,
        ),
      ],
    );

    for (final failure in const <AuthFailure>[
      UserAlreadyExistsFailure(),
      WeakPasswordFailure(),
    ]) {
      blocTest<RegisterCubit, RegisterState>(
        'TC8: emits failure ${failure.runtimeType}',
        setUp: () => stubSignUp(() async => throw failure),
        build: buildCubit,
        act: (cubit) => cubit.submit(email: email, password: 'secret1'),
        expect: () => [
          submitting,
          RegisterState(status: AuthFormStatus.failure, failure: failure),
        ],
      );
    }

    blocTest<RegisterCubit, RegisterState>(
      'TC31: clearFailure resets a failure to idle',
      build: buildCubit,
      seed: () => const RegisterState(
        status: AuthFormStatus.failure,
        failure: UserAlreadyExistsFailure(),
      ),
      act: (cubit) => cubit.clearFailure(),
      expect: () => const [RegisterState()],
    );
  });
}
