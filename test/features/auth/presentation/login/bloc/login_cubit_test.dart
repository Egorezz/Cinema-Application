import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_in.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_cubit.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSignIn extends Mock implements SignIn;

void main() {
  const user = AuthUser(id: 'u1', email: 'u@x.io');
  const submitting = LoginState(status: AuthFormStatus.submitting);

  late _MockSignIn signIn;

  setUp(() => signIn = _MockSignIn());

  void stubSignIn(Future<AuthUser> Function() answer) {
    when(
      () => signIn(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) => answer());
  }

  LoginCubit buildCubit() => LoginCubit(signIn: signIn);

  group('TC10: LoginCubit over SignIn', () {
    blocTest<LoginCubit, LoginState>(
      'TC4: passes the raw email through and emits success',
      setUp: () => stubSignIn(() async => user),
      build: buildCubit,
      act: (cubit) => cubit.submit(email: ' u@x.io ', password: 'p'),
      expect: () => const [
        submitting,
        LoginState(status: AuthFormStatus.success),
      ],
      verify: (_) =>
          verify(() => signIn(email: ' u@x.io ', password: 'p')).called(1),
    );

    blocTest<LoginCubit, LoginState>(
      'TC5: emits failure with the use case failure',
      setUp: () =>
          stubSignIn(() async => throw const InvalidCredentialsFailure()),
      build: buildCubit,
      act: (cubit) => cubit.submit(email: 'u@x.io', password: 'p'),
      expect: () => const [
        submitting,
        LoginState(
          status: AuthFormStatus.failure,
          failure: InvalidCredentialsFailure(),
        ),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'an unexpected error emits UnknownAuthFailure',
      setUp: () => stubSignIn(() async => throw StateError('boom')),
      build: buildCubit,
      act: (cubit) => cubit.submit(email: 'u@x.io', password: 'p'),
      expect: () => const [
        submitting,
        LoginState(
          status: AuthFormStatus.failure,
          failure: UnknownAuthFailure(),
        ),
      ],
      errors: () => [isA<StateError>()],
    );

    test('TC6: a second submit while signing in is ignored', () async {
      final pending = Completer<AuthUser>();
      stubSignIn(() => pending.future);
      final cubit = buildCubit();
      addTearDown(cubit.close);

      unawaited(cubit.submit(email: 'u@x.io', password: 'p'));
      unawaited(cubit.submit(email: 'u@x.io', password: 'p'));
      pending.complete(user);
      await pumpEventQueue();

      verify(() => signIn(email: 'u@x.io', password: 'p')).called(1);
      expect(cubit.state.status, AuthFormStatus.success);
    });

    group('TC30: clearFailure', () {
      blocTest<LoginCubit, LoginState>(
        'resets a failure to idle',
        build: buildCubit,
        seed: () => const LoginState(
          status: AuthFormStatus.failure,
          failure: InvalidCredentialsFailure(),
        ),
        act: (cubit) => cubit.clearFailure(),
        expect: () => const [LoginState()],
      );

      blocTest<LoginCubit, LoginState>(
        'does nothing when idle',
        build: buildCubit,
        act: (cubit) => cubit.clearFailure(),
        expect: () => const <LoginState>[],
      );

      blocTest<LoginCubit, LoginState>(
        'does nothing while submitting',
        setUp: () => stubSignIn(() => Completer<AuthUser>().future),
        build: buildCubit,
        act: (cubit) {
          unawaited(cubit.submit(email: 'u@x.io', password: 'p'));
          cubit.clearFailure();
        },
        expect: () => const [submitting],
      );
    });
  });
}
