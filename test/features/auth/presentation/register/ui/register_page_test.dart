import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/fake_app_locator.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  const email = 'new@cinema.local';
  const password = 'secret1';
  const emailField = Key('register_email');
  const passwordField = Key('register_password');
  const confirmField = Key('register_confirm');
  const submit = Key('register_submit');
  const formError = Key('auth_form_error');

  late _MockAuthRepository repository;

  setUp(() {
    repository = _MockAuthRepository();
    when(() => repository.currentUser).thenReturn(null);
    when(() => repository.authStateChanges())
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.passwordRecoveryRequests())
        .thenAnswer((_) => const Stream.empty());
  });

  void stubSignUp(Future<SignUpOutcome> Function() answer) {
    when(
      () => repository.signUp(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) => answer());
  }

  Future<void> pumpRegister(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(800, 1200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CinemaApp(
        locator: await FakeAppLocator(authRepository: repository).create(),
        initialLocation: AppRoutes.register,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillAndSubmit(
    WidgetTester tester, {
    String email = email,
    String password = password,
    String? confirm,
  }) async {
    await tester.enterText(find.byKey(emailField), email);
    await tester.enterText(find.byKey(passwordField), password);
    await tester.enterText(find.byKey(confirmField), confirm ?? password);
    await tester.tap(find.byKey(submit));
    await tester.pumpAndSettle();
  }

  Finder inField(Key field, String text) =>
      find.descendant(of: find.byKey(field), matching: find.text(text));

  testWidgets('TC39: password fields have autofill disabled', (tester) async {
    await pumpRegister(tester);

    for (final key in [passwordField, confirmField]) {
      final editable = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(key),
          matching: find.byType(EditableText),
        ),
      );
      expect(editable.autofillHints, isNull);
    }
  });

  testWidgets('TC13: short password and mismatched confirmation never sign '
      'up', (tester) async {
    await pumpRegister(tester);

    await fillAndSubmit(tester, password: '12345', confirm: 'abcdef');

    expect(inField(passwordField, AuthStrings.passwordTooShort), findsOne);
    expect(inField(confirmField, AuthStrings.passwordsDoNotMatch), findsOne);
    verifyNever(
      () => repository.signUp(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    );
  });

  testWidgets('TC14: confirmationRequired shows the check-email view', (
    tester,
  ) async {
    stubSignUp(() async => SignUpOutcome.confirmationRequired);
    await pumpRegister(tester);

    await fillAndSubmit(tester);

    expect(find.byKey(const Key('register_check_email')), findsOneWidget);
    expect(find.text(AuthStrings.checkEmailBody(email)), findsOneWidget);
    expect(find.text(AuthStrings.sameBrowserHint), findsOneWidget);
  });

  testWidgets('TC15: already registered shows the error under email and a '
      'link to login', (tester) async {
    stubSignUp(() async => throw const UserAlreadyExistsFailure());
    await pumpRegister(tester);

    await fillAndSubmit(tester);

    expect(inField(emailField, AuthStrings.userAlreadyExists), findsOne);
    await tester.tap(find.byKey(const Key('register_existing_login')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login_page')), findsOneWidget);
  });

  testWidgets('TC55: already registered offers a forgot-password link', (
    tester,
  ) async {
    stubSignUp(() async => throw const UserAlreadyExistsFailure());
    await pumpRegister(tester);
    await fillAndSubmit(tester);

    await tester.tap(
      find.byKey(const Key('register_existing_forgot_password')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('forgot_password_page')), findsOneWidget);
  });

  testWidgets('TC29: a resubmit that fails validation clears the stale '
      'server error', (tester) async {
    stubSignUp(() async => throw const UserAlreadyExistsFailure());
    await pumpRegister(tester);
    await fillAndSubmit(tester);
    expect(inField(emailField, AuthStrings.userAlreadyExists), findsOne);

    await fillAndSubmit(tester, email: 'other@cinema.local', password: '12345');

    expect(find.text(AuthStrings.userAlreadyExists), findsNothing);
    expect(inField(passwordField, AuthStrings.passwordTooShort), findsOne);
    verify(
      () => repository.signUp(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).called(1);
  });

  testWidgets('TC25: weak password is shown under the password field', (
    tester,
  ) async {
    stubSignUp(() async => throw const WeakPasswordFailure());
    await pumpRegister(tester);

    await fillAndSubmit(tester);

    expect(inField(passwordField, AuthStrings.weakPassword), findsOne);
    expect(find.byKey(formError), findsNothing);
  });

  testWidgets('TC33: a password error disappears once the field is fixed', (
    tester,
  ) async {
    await pumpRegister(tester);
    await tester.tap(find.byKey(submit));
    await tester.pumpAndSettle();
    expect(inField(passwordField, AuthStrings.passwordRequired), findsOne);

    await tester.enterText(find.byKey(passwordField), '123456');
    await tester.pumpAndSettle();

    expect(find.text(AuthStrings.passwordRequired), findsNothing);
  });

  testWidgets('TC38: a mismatch error disappears when the password is '
      'changed to match', (tester) async {
    await pumpRegister(tester);
    await fillAndSubmit(tester, password: '123456', confirm: '654321');
    expect(inField(confirmField, AuthStrings.passwordsDoNotMatch), findsOne);

    await tester.enterText(find.byKey(passwordField), '654321');
    await tester.pumpAndSettle();

    expect(find.text(AuthStrings.passwordsDoNotMatch), findsNothing);
  });

  testWidgets('TC96: signedIn does not navigate by itself', (tester) async {
    stubSignUp(() async => SignUpOutcome.signedIn);
    await pumpRegister(tester);

    await fillAndSubmit(tester);

    final page = find.byKey(const Key('register_page'));
    expect(page, findsOneWidget);
    expect(
      GoRouter.of(tester.element(page)).state.uri.toString(),
      AppRoutes.register,
    );
    expect(find.byKey(const Key('register_check_email')), findsNothing);
  });
}
