import 'dart:async';

import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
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

  Future<void> pumpHome(WidgetTester tester) async {
    await tester.pumpWidget(
      CinemaApp(
        key: UniqueKey(),
        locator: await FakeAppLocator(authRepository: repository).create(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('TC16: unauthenticated header opens login; authenticated shows '
      'the email and signs out', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.text(AuthStrings.loginButton));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login_page')), findsOneWidget);

    await pumpHome(tester);
    changes.add(user);
    await tester.pumpAndSettle();

    expect(find.text('user@cinema.local'), findsOneWidget);
    await tester.tap(find.text(AuthStrings.logoutButton));
    await tester.pump();
    verify(() => repository.signOut()).called(1);
  });

  testWidgets('TC77: a failed sign-out shows a snackbar on every tap and '
      'keeps the user signed in', (tester) async {
    when(() => repository.currentUser).thenReturn(user);
    when(() => repository.signOut())
        .thenAnswer((_) async => throw const AuthNetworkFailure());
    await pumpHome(tester);

    for (var tap = 0; tap < 2; tap++) {
      await tester.tap(find.text(AuthStrings.logoutButton));
      await tester.pump();
      await tester.pump();

      expect(find.text(AuthStrings.network), findsOneWidget, reason: '$tap');
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      expect(find.text(AuthStrings.network), findsNothing);
    }
    expect(find.text('user@cinema.local'), findsOneWidget);
    verify(() => repository.signOut()).called(2);
  });
}
