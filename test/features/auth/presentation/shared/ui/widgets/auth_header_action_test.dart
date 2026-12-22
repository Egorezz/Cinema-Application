import 'dart:async';

import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/return_path.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/fake_app_locator.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  const user = AuthUser(id: 'u1', email: 'user@cinema.local');

  late _MockAuthRepository repository;
  late StreamController<AuthUser?> changes;

  setUp(() {
    repository = _MockAuthRepository();
    changes = StreamController<AuthUser?>.broadcast();
    when(() => repository.currentUser).thenReturn(null);
    when(() => repository.authStateChanges()).thenAnswer((_) => changes.stream);
    when(() => repository.signOut()).thenAnswer((_) async {});
    when(() => repository.passwordRecoveryRequests())
        .thenAnswer((_) => const Stream.empty());
  });

  tearDown(() => changes.close());

  Future<void> pumpHome(
    WidgetTester tester, {
    Size size = const Size(1024, 900),
    String location = AppRoutes.home,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CinemaApp(
        key: UniqueKey(),
        locator: await FakeAppLocator(authRepository: repository).create(),
        initialLocation: location,
      ),
    );
    await tester.pumpAndSettle();
  }

  final account = find.byKey(const Key('header_account'));
  final email = find.byKey(const Key('header_email'));
  final logout = find.byKey(const Key('header_logout'));
  final login = find.byKey(const Key('account_login'));
  final signedOut = find.text(AuthStrings.signedOut);

  testWidgets('TC202: the guest card registration button closes the menu and '
      'opens /register', (tester) async {
    await pumpHome(tester);

    await tester.tap(account);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account_register')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('register_page')), findsOneWidget);
    expect(login, findsNothing);
  });

  testWidgets('TC203: at 360 px the guest avatar opens a bottom sheet with '
      'login and about', (tester) async {
    await pumpHome(tester, size: const Size(360, 800));

    await tester.tap(account);
    await tester.pumpAndSettle();

    final sheet = find.byType(BottomSheet);
    expect(tester.takeException(), isNull);
    expect(sheet, findsOneWidget);
    expect(find.descendant(of: sheet, matching: login), findsOneWidget);
    expect(
      find.descendant(
        of: sheet,
        matching: find.byKey(const Key('account_about')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('TC204: own sign-out shows the signed-out snackbar once', (
    tester,
  ) async {
    when(() => repository.currentUser).thenReturn(user);
    await pumpHome(tester);

    await tester.tap(account);
    await tester.pumpAndSettle();
    await tester.tap(logout);
    await tester.pumpAndSettle();
    changes.add(null);
    await tester.pumpAndSettle();

    expect(signedOut, findsOneWidget);
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();
    expect(signedOut, findsNothing);
  });

  testWidgets('TC206: a session that ends without the tap shows no snackbar', (
    tester,
  ) async {
    when(() => repository.currentUser).thenReturn(user);
    await pumpHome(tester);

    changes.add(null);
    await tester.pumpAndSettle();

    expect(signedOut, findsNothing);
  });

  testWidgets('TC16: the guest card opens login; authenticated shows '
      'the avatar menu with the email and signs out', (tester) async {
    await pumpHome(tester);

    await tester.tap(account);
    await tester.pumpAndSettle();
    expect(login, findsOneWidget);
    await tester.tap(login);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login_page')), findsOneWidget);

    await pumpHome(tester);
    changes.add(user);
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: account, matching: find.text('U')),
      findsOneWidget,
    );
    expect(email, findsNothing);
    await tester.tap(account);
    await tester.pumpAndSettle();
    expect(find.text('user@cinema.local'), findsOneWidget);
    expect(logout, findsOneWidget);

    await tester.tap(logout);
    await tester.pumpAndSettle();
    verify(() => repository.signOut()).called(1);
    expect(logout, findsNothing);
  });

  testWidgets('TC194: at 360 px the avatar opens a bottom sheet with the email '
      'and sign-out', (tester) async {
    when(() => repository.currentUser).thenReturn(user);
    await pumpHome(tester, size: const Size(360, 800));

    await tester.tap(account);
    await tester.pumpAndSettle();

    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('user@cinema.local')),
      findsOneWidget,
    );
    expect(find.descendant(of: sheet, matching: logout), findsOneWidget);
  });

  testWidgets('TC200: the profile tile closes the menu and opens /profile', (
    tester,
  ) async {
    when(() => repository.currentUser).thenReturn(user);
    await pumpHome(tester);

    await tester.tap(account);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account_profile')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('coming_soon_profile')), findsOneWidget);
    expect(email, findsNothing);
  });

  for (final blank in const ['', '  ']) {
    testWidgets('TC199: email "$blank" shows "?" in the avatar', (
      tester,
    ) async {
      when(() => repository.currentUser)
          .thenReturn(AuthUser(id: 'u1', email: blank));
      await pumpHome(tester);

      expect(tester.takeException(), isNull);
      expect(
        find.descendant(of: account, matching: find.text('?')),
        findsOneWidget,
      );
    });
  }

  testWidgets('TC77: a failed sign-out shows a snackbar on every tap and '
      'keeps the user signed in', (tester) async {
    when(() => repository.currentUser).thenReturn(user);
    when(() => repository.signOut())
        .thenAnswer((_) async => throw const AuthNetworkFailure());
    await pumpHome(tester);

    for (var tap = 0; tap < 2; tap++) {
      await tester.tap(account);
      await tester.pumpAndSettle();
      await tester.tap(logout);
      await tester.pump();
      await tester.pump();

      expect(find.text(AuthStrings.network), findsOneWidget, reason: '$tap');
      expect(signedOut, findsNothing);
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      expect(find.text(AuthStrings.network), findsNothing);
    }
    expect(account, findsOneWidget);
    verify(() => repository.signOut()).called(2);
  });

  testWidgets('TC207: the guest card login keeps the current page as from', (
    tester,
  ) async {
    const page = '/titles?type=movie';
    await pumpHome(tester, location: page);

    await tester.tap(account);
    await tester.pumpAndSettle();
    await tester.tap(login);
    await tester.pumpAndSettle();

    final router = GoRouter.of(
      tester.element(find.byKey(const Key('login_page'))),
    );
    expect(router.state.uri.toString(), AppRoutes.login.withReturnTo(page));
  });
}
