import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_cubit.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  const user = AuthUser(id: 'u1', email: 'u@x.io');
  const submitting = LoginState(status: AuthFormStatus.submitting);

  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  void stubSignIn(Future<AuthUser> Function() answer) {
    when(
      () => repository.signIn(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) => answer());
  }

  blocTest<LoginCubit, LoginState>(
    'TC4: signs in with the trimmed email and emits success',
    setUp: () => stubSignIn(() async => user),
    build: () => LoginCubit(repository),
    act: (cubit) => cubit.submit(email: ' u@x.io ', password: 'p'),
    expect: () => const [
      submitting,
      LoginState(status: AuthFormStatus.success),
    ],
    verify: (_) =>
        verify(() => repository.signIn(email: 'u@x.io', password: 'p'))
            .called(1),
  );

  blocTest<LoginCubit, LoginState>(
    'TC5: emits failure with the repository failure',
    setUp: () =>
        stubSignIn(() async => throw const InvalidCredentialsFailure()),
    build: () => LoginCubit(repository),
    act: (cubit) => cubit.submit(email: 'u@x.io', password: 'p'),
    expect: () => const [
      submitting,
      LoginState(
        status: AuthFormStatus.failure,
        failure: InvalidCredentialsFailure(),
      ),
    ],
  );

  test('TC6: a second submit while signing in is ignored', () async {
    final pending = Completer<AuthUser>();
    stubSignIn(() => pending.future);
    final cubit = LoginCubit(repository);
    addTearDown(cubit.close);

    unawaited(cubit.submit(email: 'u@x.io', password: 'p'));
    unawaited(cubit.submit(email: 'u@x.io', password: 'p'));
    pending.complete(user);
    await pumpEventQueue();

    verify(() => repository.signIn(email: 'u@x.io', password: 'p')).called(1);
    expect(cubit.state.status, AuthFormStatus.success);
  });

  group('TC30: clearFailure', () {
    blocTest<LoginCubit, LoginState>(
      'resets a failure to idle',
      build: () => LoginCubit(repository),
      seed: () => const LoginState(
        status: AuthFormStatus.failure,
        failure: InvalidCredentialsFailure(),
      ),
      act: (cubit) => cubit.clearFailure(),
      expect: () => const [LoginState()],
    );

    blocTest<LoginCubit, LoginState>(
      'does nothing when idle',
      build: () => LoginCubit(repository),
      act: (cubit) => cubit.clearFailure(),
      expect: () => const <LoginState>[],
    );

    blocTest<LoginCubit, LoginState>(
      'does nothing while submitting',
      setUp: () => stubSignIn(() => Completer<AuthUser>().future),
      build: () => LoginCubit(repository),
      act: (cubit) {
        unawaited(cubit.submit(email: 'u@x.io', password: 'p'));
        cubit.clearFailure();
      },
      expect: () => const [submitting],
    );
  });
}
