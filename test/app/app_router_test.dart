import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/not_found_page.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_app_locator.dart';
import '../helpers/fake_auth_repository.dart';

void main() {
  const user = AuthUser(id: 'u1', email: 'user@cinema.local');

  Future<void> pumpAt(
    WidgetTester tester,
    String location, {
    FakeAuthRepository? repository,
    bool isAdmin = false,
    Uri? launchUri,
  }) async {
    tester.view
      ..physicalSize = const Size(800, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CinemaApp(
        locator: FakeAppLocator(
          authRepository: repository,
          isAdmin: isAdmin,
          launchUri: launchUri,
        ).create(),
        initialLocation: location,
      ),
    );
    await tester.pumpAndSettle();
  }

  String currentLocation(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first)).state.uri
          .toString();

  testWidgets('TC2: deep link /about shows AboutPage', (tester) async {
    await pumpAt(tester, AppRoutes.about);

    expect(find.byKey(const Key('about_page')), findsOneWidget);
    expect(find.byKey(const Key('home_page')), findsNothing);
  });

  for (final (path, pageKey) in const [
    (AppRoutes.login, 'login_page'),
    (AppRoutes.register, 'register_page'),
  ]) {
    testWidgets('TC17: deep link $path opens its page', (tester) async {
      await pumpAt(tester, path);

      expect(find.byKey(Key(pageKey)), findsOneWidget);
    });
  }

  testWidgets('TC3: unknown path shows NotFoundPage with a way home', (
    tester,
  ) async {
    await pumpAt(tester, '/no-such-page');

    expect(find.byType(NotFoundPage), findsOneWidget);
    expect(find.text('/no-such-page'), findsOneWidget);

    await tester.tap(find.text(AppStrings.toHome));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home_page')), findsOneWidget);
  });

  testWidgets('TC4: tapping the about link on home opens AboutPage', (
    tester,
  ) async {
    await pumpAt(tester, AppRoutes.home);

    await tester.tap(find.text(AppStrings.aboutLink));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('about_page')), findsOneWidget);
  });

  testWidgets('TC8: guest on /watch/1 logs in and returns to /watch/1', (
    tester,
  ) async {
    await pumpAt(tester, '/watch/1');
    expect(find.byKey(const Key('login_page')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login_email')),
      'user@cinema.local',
    );
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'user12345',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('coming_soon_watch_episode')), findsOneWidget);
    expect(find.text('Эпизод 1'), findsOneWidget);
    expect(currentLocation(tester), '/watch/1');
  });

  testWidgets('TC9: signing out on /profile redirects to login', (
    tester,
  ) async {
    final repository = FakeAuthRepository(user: user);
    await pumpAt(tester, AppRoutes.profile, repository: repository);
    expect(find.byKey(const Key('coming_soon_profile')), findsOneWidget);

    repository.emit(null);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_page')), findsOneWidget);
  });

  final recoveryLaunch = Uri.parse(
    'http://localhost:3000/reset-password?code=x',
  );

  testWidgets('TC16: TC52 regression — a recovery request opens the '
      'reset-password form', (tester) async {
    final repository = FakeAuthRepository(user: user);
    await pumpAt(
      tester,
      AppRoutes.home,
      repository: repository,
      launchUri: recoveryLaunch,
    );

    repository.emitRecovery();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reset_password_page')), findsOneWidget);
    expect(find.byKey(const Key('reset_password_new')), findsOneWidget);
  });

  testWidgets('TC17: a recovery request on /reset-password does not '
      'navigate again', (tester) async {
    final repository = FakeAuthRepository(user: user);
    await pumpAt(
      tester,
      AppRoutes.resetPassword,
      repository: repository,
      launchUri: recoveryLaunch,
    );

    repository.emitRecovery();
    await tester.pumpAndSettle();

    expect(currentLocation(tester), AppRoutes.resetPassword);
    expect(find.byKey(const Key('reset_password_page')), findsOneWidget);
    expect(find.byKey(const Key('reset_password_new')), findsOneWidget);
  });

  for (final (path, pageKey, detail) in const [
    ('/watch/1', 'coming_soon_watch_episode', 'Эпизод 1'),
    ('/watch/movie/5', 'coming_soon_watch_movie', 'Фильм 5'),
    (AppRoutes.subscriptions, 'coming_soon_subscriptions', null),
    (AppRoutes.profile, 'coming_soon_profile', null),
    (AppRoutes.admin, 'coming_soon_admin', null),
  ]) {
    testWidgets('TC14: signed-in admin deep link $path opens $pageKey', (
      tester,
    ) async {
      await pumpAt(
        tester,
        path,
        repository: FakeAuthRepository(user: user),
        isAdmin: true,
      );

      expect(find.byKey(Key(pageKey)), findsOneWidget);
      if (detail != null) expect(find.text(detail), findsOneWidget);
    });
  }
}
