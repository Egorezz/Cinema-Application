import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  const submitting = ResetPasswordState(status: AuthFormStatus.submitting);

  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  void stubUpdate(Future<void> Function() answer) {
    when(() => repository.updatePassword(password: any(named: 'password')))
        .thenAnswer((_) => answer());
  }

  group('TC47: submit', () {
    blocTest<ResetPasswordCubit, ResetPasswordState>(
      'updates the password and emits success',
      setUp: () => stubUpdate(() async {}),
      build: () => ResetPasswordCubit(repository),
      act: (cubit) => cubit.submit(password: 'newpass1'),
      expect: () => const [
        submitting,
        ResetPasswordState(status: AuthFormStatus.success),
      ],
      verify: (_) =>
          verify(() => repository.updatePassword(password: 'newpass1'))
              .called(1),
    );

    blocTest<ResetPasswordCubit, ResetPasswordState>(
      'emits failure when the password is the same',
      setUp: () => stubUpdate(() async => throw const SamePasswordFailure()),
      build: () => ResetPasswordCubit(repository),
      act: (cubit) => cubit.submit(password: 'newpass1'),
      expect: () => const [
        submitting,
        ResetPasswordState(
          status: AuthFormStatus.failure,
          failure: SamePasswordFailure(),
        ),
      ],
    );
  });
}
