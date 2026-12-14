import 'dart:async';

import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_failure_message.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/fake_app_locator.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  const email = 'user@cinema.local';
  const password = 'user12345';
  const user = AuthUser(id: 'u1', email: email);
  const emailField = Key('login_email');
  const passwordField = Key('login_password');
  const submit = Key('login_submit');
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

  void stubSignIn(Future<AuthUser> Function() answer) {
    when(
      () => repository.signIn(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) => answer());
  }

  Future<void> pumpLogin(
    WidgetTester tester, {
    String location = AppRoutes.login,
  }) async {
    tester.view
      ..physicalSize = const Size(800, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CinemaApp(
        locator: await FakeAppLocator(authRepository: repository).create(),
        initialLocation: location,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillAndSubmit(WidgetTester tester) async {
    await tester.enterText(find.byKey(emailField), email);
    await tester.enterText(find.byKey(passwordField), password);
    await tester.tap(find.byKey(submit));
    await tester.pump();
  }

  testWidgets('TC39: the password field keeps autofill and has the eye', (
    tester,
  ) async {
    await pumpLogin(tester);

    final editable = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(passwordField),
        matching: find.byType(EditableText),
      ),
    );

    expect(editable.autofillHints, [AutofillHints.password]);
    expect(find.byTooltip(AuthStrings.showPassword), findsOneWidget);
  });

  testWidgets('TC34: an email error disappears once the email is valid', (
    tester,
  ) async {
    await pumpLogin(tester);
    await tester.tap(find.byKey(submit));
    await tester.pump();
    expect(find.text(AuthStrings.emailRequired), findsOneWidget);

    await tester.enterText(find.byKey(emailField), email);
    await tester.pump();

    expect(find.text(AuthStrings.emailRequired), findsNothing);
  });

  testWidgets('TC9:empty fields show required errors and never sign in', (
    tester,
  ) async {
    await pumpLogin(tester);

    await tester.tap(find.byKey(submit));
    await tester.pump();

    expect(find.text(AuthStrings.emailRequired), findsOneWidget);
    expect(find.text(AuthStrings.passwordRequired), findsOneWidget);
    verifyNever(
      () => repository.signIn(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    );
  });

  testWidgets('TC10: pending sign-in shows a spinner and disables the form', (
    tester,
  ) async {
    final pending = Completer<AuthUser>();
    stubSignIn(() => pending.future);
    await pumpLogin(tester);

    await fillAndSubmit(tester);

    expect(
      find.descendant(
        of: find.byKey(submit),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(
      find.descendant(
        of: find.byKey(submit),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      ),
    );
    expect(button.onPressed, isNull);
    for (final field in [emailField, passwordField]) {
      final textField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(field),
          matching: find.byType(TextField),
        ),
      );
      expect(textField.enabled, isFalse);
    }

    pending.complete(user);
    await tester.pumpAndSettle();
  });

  testWidgets('TC11: unconfirmed email shows its message above the button', (
    tester,
  ) async {
    stubSignIn(() async => throw const EmailNotConfirmedFailure());
    await pumpLogin(tester);

    await fillAndSubmit(tester);
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(formError)).data,
      AuthStrings.emailNotConfirmed,
    );
  });

  testWidgets('TC96: successful sign-in does not navigate by itself', (
    tester,
  ) async {
    stubSignIn(() async => user);
    const location = '/login?from=%2Fprofile';
    await pumpLogin(tester, location: location);

    await fillAndSubmit(tester);
    await tester.pumpAndSettle();

    verify(() => repository.signIn(email: email, password: password)).called(1);
    final page = find.byKey(const Key('login_page'));
    expect(page, findsOneWidget);
    expect(GoRouter.of(tester.element(page)).state.uri.toString(), location);
  });

  testWidgets('TC15: the register link keeps the return-to URL', (
    tester,
  ) async {
    await pumpLogin(tester, location: '/login?from=%2Fprofile');

    await tester.tap(find.byKey(const Key('login_to_register')));
    await tester.pumpAndSettle();

    final page = find.byKey(const Key('register_page'));
    expect(page, findsOneWidget);
    expect(
      GoRouter.of(tester.element(page)).state.uri.toString(),
      '/register?from=%2Fprofile',
    );
  });

  testWidgets('TC66: the register link drops an unsafe return path', (
    tester,
  ) async {
    await pumpLogin(tester, location: '/login?from=%2F%2Fevil.com');

    await tester.tap(find.byKey(const Key('login_to_register')));
    await tester.pumpAndSettle();

    final page = find.byKey(const Key('register_page'));
    expect(page, findsOneWidget);
    expect(
      GoRouter.of(tester.element(page)).state.uri.toString(),
      AppRoutes.register,
    );
  });

  testWidgets('TC50: the forgot-password link opens the recovery page', (
    tester,
  ) async {
    await pumpLogin(tester);

    await tester.tap(find.byKey(const Key('login_forgot_password')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('forgot_password_page')), findsOneWidget);
  });

  testWidgets('TC64: the forgot-password link keeps the return path', (
    tester,
  ) async {
    await pumpLogin(tester, location: '/login?from=%2Fwatch%2F1');

    await tester.tap(find.byKey(const Key('login_forgot_password')));
    await tester.pumpAndSettle();

    final page = find.byKey(const Key('forgot_password_page'));
    expect(
      GoRouter.of(tester.element(page)).state.uri.queryParameters['from'],
      '/watch/1',
    );
  });

  for (final failure in const <AuthFailure>[
    InvalidCredentialsFailure(),
    AuthNetworkFailure(),
    RateLimitedFailure(),
    UnknownAuthFailure(),
  ]) {
    testWidgets('TC26: ${failure.runtimeType} is shown above the button', (
      tester,
    ) async {
      stubSignIn(() async => throw failure);
      await pumpLogin(tester);

      await fillAndSubmit(tester);
      await tester.pumpAndSettle();

      expect(tester.widget<Text>(find.byKey(formError)).data, failure.message);
    });
  }
}
