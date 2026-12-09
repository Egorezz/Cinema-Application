import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_cubit.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  const email = 'new@cinema.local';
  const submitting = RegisterState(status: AuthFormStatus.submitting);

  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  void stubSignUp(Future<SignUpOutcome> Function() answer) {
    when(
      () => repository.signUp(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) => answer());
  }

  blocTest<RegisterCubit, RegisterState>(
    'TC7: confirmationRequired emits success with the outcome and email',
    setUp: () => stubSignUp(() async => SignUpOutcome.confirmationRequired),
    build: () => RegisterCubit(repository),
    act: (cubit) => cubit.submit(email: ' $email ', password: 'secret1'),
    expect: () => const [
      submitting,
      RegisterState(
        status: AuthFormStatus.success,
        outcome: SignUpOutcome.confirmationRequired,
        email: email,
      ),
    ],
  );

  blocTest<RegisterCubit, RegisterState>(
    'TC28: signedIn emits success with the outcome and email',
    setUp: () => stubSignUp(() async => SignUpOutcome.signedIn),
    build: () => RegisterCubit(repository),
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
      build: () => RegisterCubit(repository),
      act: (cubit) => cubit.submit(email: email, password: 'secret1'),
      expect: () => [
        submitting,
        RegisterState(status: AuthFormStatus.failure, failure: failure),
      ],
    );
  }

  blocTest<RegisterCubit, RegisterState>(
    'TC31: clearFailure resets a failure to idle',
    build: () => RegisterCubit(repository),
    seed: () => const RegisterState(
      status: AuthFormStatus.failure,
      failure: UserAlreadyExistsFailure(),
    ),
    act: (cubit) => cubit.clearFailure(),
    expect: () => const [RegisterState()],
  );
}
