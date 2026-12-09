import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  const submitting = ForgotPasswordState(status: AuthFormStatus.submitting);

  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  void stubReset(Future<void> Function() answer) {
    when(
      () => repository.sendPasswordReset(
        email: any(named: 'email'),
        returnTo: any(named: 'returnTo'),
      ),
    ).thenAnswer((_) => answer());
  }

  group('TC46: submit', () {
    blocTest<ForgotPasswordCubit, ForgotPasswordState>(
      'sends the trimmed email and emits success',
      setUp: () => stubReset(() async {}),
      build: () => ForgotPasswordCubit(repository),
      act: (cubit) => cubit.submit(email: ' u@x.io '),
      expect: () => const [
        submitting,
        ForgotPasswordState(status: AuthFormStatus.success),
      ],
      verify: (_) =>
          verify(() => repository.sendPasswordReset(email: 'u@x.io')).called(1),
    );

    for (final failure in const <AuthFailure>[
      RateLimitedFailure(),
      AuthNetworkFailure(),
    ]) {
      blocTest<ForgotPasswordCubit, ForgotPasswordState>(
        'emits failure with ${failure.runtimeType}',
        setUp: () => stubReset(() async => throw failure),
        build: () => ForgotPasswordCubit(repository),
        act: (cubit) => cubit.submit(email: 'u@x.io'),
        expect: () => [
          submitting,
          ForgotPasswordState(status: AuthFormStatus.failure, failure: failure),
        ],
      );
    }
  });
}
