import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/usecases/send_password_reset.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSendPasswordReset extends Mock implements SendPasswordReset;

void main() {
  const submitting = ForgotPasswordState(status: AuthFormStatus.submitting);

  late _MockSendPasswordReset sendPasswordReset;

  setUp(() => sendPasswordReset = _MockSendPasswordReset());

  void stubReset(Future<String> Function() answer) {
    when(
      () => sendPasswordReset(
        email: any(named: 'email'),
        returnTo: any(named: 'returnTo'),
      ),
    ).thenAnswer((_) => answer());
  }

  ForgotPasswordCubit buildCubit() =>
      ForgotPasswordCubit(sendPasswordReset: sendPasswordReset);

  group('TC12: ForgotPasswordCubit over SendPasswordReset', () {
    group('TC46: submit', () {
      blocTest<ForgotPasswordCubit, ForgotPasswordState>(
        'passes the raw email and emits success with the returned email',
        setUp: () => stubReset(() async => 'u@x.io'),
        build: buildCubit,
        act: (cubit) => cubit.submit(email: ' u@x.io '),
        expect: () => const [
          submitting,
          ForgotPasswordState(status: AuthFormStatus.success, email: 'u@x.io'),
        ],
        verify: (_) =>
            verify(() => sendPasswordReset(email: ' u@x.io ')).called(1),
      );

      for (final failure in const <AuthFailure>[
        RateLimitedFailure(),
        AuthNetworkFailure(),
      ]) {
        blocTest<ForgotPasswordCubit, ForgotPasswordState>(
          'emits failure with ${failure.runtimeType}',
          setUp: () => stubReset(() async => throw failure),
          build: buildCubit,
          act: (cubit) => cubit.submit(email: 'u@x.io'),
          expect: () => [
            submitting,
            ForgotPasswordState(
              status: AuthFormStatus.failure,
              failure: failure,
            ),
          ],
        );
      }
    });
  });
}
