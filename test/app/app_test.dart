import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_app_locator.dart';
import '../helpers/fake_auth_repository.dart';

void main() {
  testWidgets('TC1: CinemaApp shows the home page on start', (tester) async {
    await tester.pumpWidget(
      CinemaApp(locator: await const FakeAppLocator().create()),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home_page')), findsOneWidget);
  });

  testWidgets('TC14: CinemaApp wires a light theme and no dark theme', (
    tester,
  ) async {
    await tester.pumpWidget(
      CinemaApp(locator: await const FakeAppLocator().create()),
    );

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme, isNotNull);
    expect(app.theme?.brightness, Brightness.light);
    expect(app.darkTheme, isNull);
  });

  testWidgets('TC184: sign-in redirect to the return path replaces the '
      'history entry', (tester) async {
    tester.view
      ..physicalSize = const Size(800, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final reports = <Map<Object?, Object?>>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.navigation,
      (call) async {
        if (call.method == 'routeInformationUpdated') {
          reports.add(call.arguments as Map<Object?, Object?>);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.navigation,
        null,
      ),
    );
    final repository = FakeAuthRepository();
    await tester.pumpWidget(
      CinemaApp(
        locator: await FakeAppLocator(authRepository: repository).create(),
        initialLocation: '/watch/1',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login_page')), findsOneWidget);
    reports.clear();

    repository.emit(const AuthUser(id: 'u1', email: 'user@cinema.local'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('player_page')), findsOneWidget);
    final watchReports = reports.where((r) => r['uri'] == '/watch/1');
    expect(watchReports, isNotEmpty);
    expect(watchReports.map((r) => r['replace']), everyElement(isTrue));
  });
}
