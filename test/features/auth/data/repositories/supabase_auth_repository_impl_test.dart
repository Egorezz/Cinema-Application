import 'package:cinema_app/features/auth/data/repositories/supabase_auth_repository_impl.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _MockGoTrueClient extends Mock implements sb.GoTrueClient;

sb.User _user(String id) => sb.User(
  id: id,
  appMetadata: const {},
  userMetadata: const {},
  aud: 'authenticated',
  email: '$id@cinema.local',
  createdAt: '2026-01-01T00:00:00Z',
);

sb.Session _session(sb.User user) =>
    sb.Session(accessToken: 'token', tokenType: 'bearer', user: user);

void main() {
  const resetUrl = 'http://localhost:3000/reset-password';

  late _MockGoTrueClient auth;
  late SupabaseAuthRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(sb.UserAttributes());
    registerFallbackValue(sb.SignOutScope.local);
  });

  setUp(() {
    auth = _MockGoTrueClient();
    repository = SupabaseAuthRepositoryImpl(
      auth,
      passwordResetRedirectUrl: resetUrl,
    );
  });

  void stubSignIn(Object error) => when(
    () => auth.signInWithPassword(
      email: any(named: 'email'),
      password: any(named: 'password'),
    ),
  ).thenThrow(error);

  void stubSignUp(Object error) => when(
    () => auth.signUp(
      email: any(named: 'email'),
      password: any(named: 'password'),
    ),
  ).thenThrow(error);

  Future<void> signIn() => repository.signIn(email: 'a@b.c', password: 'p');
  Future<void> signUp() => repository.signUp(email: 'a@b.c', password: 'p');

  test('TC1: signIn maps invalid_credentials to InvalidCredentialsFailure', () {
    stubSignIn(
      const sb.AuthApiException(
        'Invalid login credentials',
        statusCode: '400',
        code: 'invalid_credentials',
      ),
    );

    expect(signIn, throwsA(isA<InvalidCredentialsFailure>()));
  });

  test('TC2: signIn maps email_not_confirmed to EmailNotConfirmedFailure', () {
    stubSignIn(
      const sb.AuthApiException(
        'Email not confirmed',
        statusCode: '400',
        code: 'email_not_confirmed',
      ),
    );

    expect(signIn, throwsA(isA<EmailNotConfirmedFailure>()));
  });

  test('TC3: signUp maps existing user, network and unknown errors', () async {
    stubSignUp(
      const sb.AuthApiException(
        'User already registered',
        statusCode: '422',
        code: 'user_already_exists',
      ),
    );
    await expectLater(signUp, throwsA(isA<UserAlreadyExistsFailure>()));

    stubSignUp(sb.AuthRetryableFetchException());
    await expectLater(signUp, throwsA(isA<AuthNetworkFailure>()));

    stubSignUp(
      const sb.AuthApiException('?', statusCode: '400', code: 'something_new'),
    );
    await expectLater(signUp, throwsA(isA<UnknownAuthFailure>()));
  });

  test('TC153: maps by exception type and code only, never by status or '
      'message', () async {
    stubSignIn(
      const sb.AuthApiException('Invalid login credentials', statusCode: '400'),
    );
    await expectLater(signIn, throwsA(isA<UnknownAuthFailure>()));

    when(
      () => auth.resetPasswordForEmail(
        any(),
        redirectTo: any(named: 'redirectTo'),
      ),
    ).thenThrow(const sb.AuthApiException('Too many', statusCode: '429'));
    await expectLater(
      repository.sendPasswordReset(email: 'a@b.c'),
      throwsA(isA<UnknownAuthFailure>()),
    );

    stubSignUp(
      sb.AuthWeakPasswordException(
        message: 'Password is too weak',
        statusCode: '422',
        reasons: const ['length'],
      ),
    );
    await expectLater(signUp, throwsA(isA<WeakPasswordFailure>()));
  });

  test('TC4: signUp returns signedIn with a session, else '
      'confirmationRequired', () async {
    final user = _user('u1');
    when(
      () => auth.signUp(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => sb.AuthResponse(user: user));
    expect(
      await repository.signUp(email: 'a@b.c', password: 'p'),
      SignUpOutcome.confirmationRequired,
    );

    when(
      () => auth.signUp(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => sb.AuthResponse(session: _session(user)));
    expect(
      await repository.signUp(email: 'a@b.c', password: 'p'),
      SignUpOutcome.signedIn,
    );
  });

  test('TC5: authStateChanges maps sessions to users without duplicates', () {
    final u1 = _user('u1');
    when(() => auth.onAuthStateChange).thenAnswer(
      (_) => Stream.fromIterable([
        sb.AuthState(sb.AuthChangeEvent.signedIn, _session(u1)),
        sb.AuthState(sb.AuthChangeEvent.tokenRefreshed, _session(u1)),
        const sb.AuthState(sb.AuthChangeEvent.signedOut, null),
      ]),
    );

    expect(
      repository.authStateChanges(),
      emitsInOrder([
        const AuthUser(id: 'u1', email: 'u1@cinema.local'),
        null,
        emitsDone,
      ]),
    );
  });

  test('TC13: signOut maps a network error to AuthNetworkFailure', () {
    when(() => auth.signOut()).thenThrow(sb.AuthRetryableFetchException());
    when(() => auth.currentSession).thenReturn(_session(_user('u1')));

    expect(repository.signOut, throwsA(isA<AuthNetworkFailure>()));
  });

  test('TC14: signOut completes when the network fails after the local '
      'session is cleared', () async {
    when(() => auth.signOut()).thenThrow(sb.AuthRetryableFetchException());
    when(() => auth.currentSession).thenReturn(null);

    await expectLater(repository.signOut(), completes);
  });

  test('TC15: signUp of an already registered email throws '
      'UserAlreadyExistsFailure', () async {
    final hidden = sb.User.fromJson({
      'id': 'fake',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'aud': 'authenticated',
      'email': 'user@cinema.local',
      'created_at': '2026-01-01T00:00:00Z',
      'identities': <dynamic>[],
    })!;
    when(
      () => auth.signUp(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => sb.AuthResponse(user: hidden));

    await expectLater(signUp, throwsA(isA<UserAlreadyExistsFailure>()));
  });

  test('TC9: TC42 sendPasswordReset sends the email unchanged with the '
      'redirect URL and maps the rate limit', () async {
    when(
      () => auth.resetPasswordForEmail(
        any(),
        redirectTo: any(named: 'redirectTo'),
      ),
    ).thenAnswer((_) async {});

    await repository.sendPasswordReset(email: ' a@b.c ');

    verify(() => auth.resetPasswordForEmail(' a@b.c ', redirectTo: resetUrl))
        .called(1);

    when(
      () => auth.resetPasswordForEmail(
        any(),
        redirectTo: any(named: 'redirectTo'),
      ),
    ).thenThrow(
      const sb.AuthApiException(
        'Rate limit',
        statusCode: '429',
        code: 'over_email_send_rate_limit',
      ),
    );
    await expectLater(
      repository.sendPasswordReset(email: 'a@b.c'),
      throwsA(isA<RateLimitedFailure>()),
    );
  });

  test('TC62: sendPasswordReset carries a safe return path in the '
      'redirect URL', () async {
    when(
      () => auth.resetPasswordForEmail(
        any(),
        redirectTo: any(named: 'redirectTo'),
      ),
    ).thenAnswer((_) async {});

    await repository.sendPasswordReset(email: 'a@b.c', returnTo: '/watch/1');
    await repository.sendPasswordReset(email: 'a@b.c', returnTo: '//evil.com');

    verify(
      () => auth.resetPasswordForEmail(
        'a@b.c',
        redirectTo: '$resetUrl?from=%2Fwatch%2F1',
      ),
    ).called(1);
    verify(() => auth.resetPasswordForEmail('a@b.c', redirectTo: resetUrl))
        .called(1);
  });

  test('TC43: updatePassword sends the new password and maps '
      'same_password', () async {
    when(
      () => auth.updateUser(any()),
    ).thenAnswer((_) async => sb.UserResponse.fromJson(_user('u1').toJson()));

    await repository.updatePassword(password: 'newpass1');

    final attributes =
        verify(() => auth.updateUser(captureAny())).captured.single
            as sb.UserAttributes;
    expect(attributes.password, 'newpass1');

    when(() => auth.updateUser(any())).thenThrow(
      const sb.AuthApiException(
        'New password should be different from the old password.',
        statusCode: '422',
        code: 'same_password',
      ),
    );
    await expectLater(
      repository.updatePassword(password: 'newpass1'),
      throwsA(isA<SamePasswordFailure>()),
    );
  });

  test('TC44: passwordRecoveryRequests emits only recovery events with the '
      'recovery session user', () {
    final u1 = _user('u1');
    when(() => auth.onAuthStateChange).thenAnswer(
      (_) => Stream.fromIterable([
        sb.AuthState(sb.AuthChangeEvent.signedIn, _session(u1)),
        const sb.AuthState(sb.AuthChangeEvent.passwordRecovery, null),
        sb.AuthState(sb.AuthChangeEvent.passwordRecovery, _session(u1)),
        sb.AuthState(sb.AuthChangeEvent.userUpdated, _session(u1)),
      ]),
    );

    expect(
      repository.passwordRecoveryRequests(),
      emitsInOrder([
        const AuthUser(id: 'u1', email: 'u1@cinema.local'),
        emitsDone,
      ]),
    );
  });

  test('TC147: passwordRecoveryRequests ignores broadcast recovery events', () {
    final u1 = _user('u1');
    when(() => auth.onAuthStateChange).thenAnswer(
      (_) => Stream.fromIterable([
        sb.AuthState(
          sb.AuthChangeEvent.passwordRecovery,
          _session(u1),
          fromBroadcast: true,
        ),
        sb.AuthState(sb.AuthChangeEvent.passwordRecovery, _session(u1)),
      ]),
    );

    expect(
      repository.passwordRecoveryRequests(),
      emitsInOrder([
        const AuthUser(id: 'u1', email: 'u1@cinema.local'),
        emitsDone,
      ]),
    );
  });

  test('TC9: passwordRecoveryRequests forwards recovery events without a '
      'constructor flag', () async {
    final u1 = _user('u1');
    when(() => auth.onAuthStateChange).thenAnswer(
      (_) => Stream.fromIterable([
        sb.AuthState(sb.AuthChangeEvent.passwordRecovery, _session(u1)),
      ]),
    );

    expect(await repository.passwordRecoveryRequests().toList(), hasLength(1));
  });

  test('TC9: updatePassword calls updateUser and never signOut', () async {
    when(
      () => auth.updateUser(any()),
    ).thenAnswer((_) async => sb.UserResponse.fromJson(_user('u1').toJson()));

    await repository.updatePassword(password: 'newpass1');

    verify(() => auth.updateUser(any())).called(1);
    verifyNever(() => auth.signOut(scope: any(named: 'scope')));
  });

  group('TC8: signOutEverywhere', () {
    test('TC8: signs out with the global scope', () async {
      when(() => auth.signOut(scope: any(named: 'scope')))
          .thenAnswer((_) async {});

      await repository.signOutEverywhere();

      verify(() => auth.signOut(scope: sb.SignOutScope.global)).called(1);
    });

    test('TC8: maps a network error to AuthNetworkFailure', () async {
      when(() => auth.signOut(scope: any(named: 'scope')))
          .thenThrow(sb.AuthRetryableFetchException());

      await expectLater(
        repository.signOutEverywhere(),
        throwsA(isA<AuthNetworkFailure>()),
      );
    });
  });
}
