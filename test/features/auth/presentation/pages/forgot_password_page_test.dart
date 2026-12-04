import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';

void main() {
  const emailField = Key('forgot_password_email');
  const submit = Key('forgot_password_submit');

  Future<FakeAuthRepository> pumpPage(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(800, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = FakeAuthRepository();
    await tester.pumpWidget(
      CinemaApp(
        dependencies: fakeDependencies(authRepository: repository),
        initialLocation: AppRoutes.forgotPassword,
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
}
