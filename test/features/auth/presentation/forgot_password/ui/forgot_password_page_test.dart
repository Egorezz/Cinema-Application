import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../helpers/fake_app_locator.dart';
import '../../../../../helpers/fake_auth_repository.dart';

void main() {
  const emailField = Key('forgot_password_email');
  const submit = Key('forgot_password_submit');

  Future<FakeAuthRepository> pumpPage(
    WidgetTester tester, {
    String location = AppRoutes.forgotPassword,
  }) async {
    tester.view
      ..physicalSize = const Size(800, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = FakeAuthRepository();
    await tester.pumpWidget(
      CinemaApp(
        locator: await FakeAppLocator(authRepository: repository).create(),
        initialLocation: location,
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('TC48: invalid email is rejected, a valid one shows the '
      'check-email view', (tester) async {
    final repository = await pumpPage(tester);

    await tester.enterText(find.byKey(emailField), 'not-an-email');
    await tester.tap(find.byKey(submit));
    await tester.pumpAndSettle();

    expect(find.text(AuthStrings.emailInvalid), findsOneWidget);
    expect(repository.lastResetEmail, isNull);

    await tester.enterText(find.byKey(emailField), ' user@cinema.local ');
    await tester.tap(find.byKey(submit));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('forgot_password_check_email')),
      findsOneWidget,
    );
    expect(
      find.text(AuthStrings.resetEmailSentBody('user@cinema.local')),
      findsOneWidget,
    );
    expect(repository.lastResetEmail, 'user@cinema.local');
  });

  testWidgets('TC63: the return path goes into the email and back to login', (
    tester,
  ) async {
    final repository = await pumpPage(
      tester,
      location: '/forgot-password?from=%2Fwatch%2F1',
    );

    await tester.tap(find.byKey(const Key('forgot_password_to_login')));
    await tester.pumpAndSettle();
    final login = find.byKey(const Key('login_page'));
    expect(
      GoRouter.of(tester.element(login)).state.uri.queryParameters['from'],
      '/watch/1',
    );

    GoRouter.of(tester.element(login)).go('/forgot-password?from=%2Fwatch%2F1');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(emailField), 'user@cinema.local');
    await tester.tap(find.byKey(submit));
    await tester.pumpAndSettle();

    expect(repository.lastResetReturnTo, '/watch/1');
  });

  testWidgets('TC63: an unsafe return path is dropped', (tester) async {
    final repository = await pumpPage(
      tester,
      location: '/forgot-password?from=%2F%2Fevil.com',
    );

    await tester.enterText(find.byKey(emailField), 'user@cinema.local');
    await tester.tap(find.byKey(submit));
    await tester.pumpAndSettle();

    expect(repository.lastResetReturnTo, isNull);
  });
}
