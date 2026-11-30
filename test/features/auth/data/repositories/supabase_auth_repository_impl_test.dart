import 'package:cinema_app/core/l10n/auth_strings.dart';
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
  late _MockGoTrueClient auth;
  late SupabaseAuthRepositoryImpl repository;

  setUp(() {
    auth = _MockGoTrueClient();
    repository = SupabaseAuthRepositoryImpl(auth);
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

    expect(
      signIn,
      throwsA(
        isA<InvalidCredentialsFailure>().having(
          (f) => f.message,
          'message',
          'Неверный email или пароль',
        ),
      ),
    );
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
    await expectLater(
      signUp,
      throwsA(
        isA<AuthNetworkFailure>().having(
          (f) => f.message,
          'message',
          AuthStrings.network,
        ),
      ),
    );

    stubSignUp(
      const sb.AuthApiException('?', statusCode: '400', code: 'something_new'),
    );
    await expectLater(signUp, throwsA(isA<UnknownAuthFailure>()));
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
}
