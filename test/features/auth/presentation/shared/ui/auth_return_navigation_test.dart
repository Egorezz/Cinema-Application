import 'package:cinema_app/app/app.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../helpers/fake_app_locator.dart';

void main() {
  Future<List<Map<Object?, Object?>>> pumpLogin(WidgetTester tester) async {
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
    await tester.pumpWidget(
      CinemaApp(
        locator: await const FakeAppLocator().create(),
        initialLocation: '/login?from=/watch/1',
      ),
    );
    await tester.pumpAndSettle();
    reports.clear();
    return reports;
  }

  String currentLocation(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first)).state.uri
          .toString();

  Future<void> expectReplacedTo(
    WidgetTester tester,
    List<Map<Object?, Object?>> reports,
    String location,
  ) async {
    expect(currentLocation(tester), location);
    final reported = reports.where((r) => r['uri'] == location);
    expect(reported, isNotEmpty);
    expect(reported.map((r) => r['replace']), everyElement(isTrue));
  }

  testWidgets('TC185: login to register keeps from and replaces the entry', (
    tester,
  ) async {
    final reports = await pumpLogin(tester);

    await tester.tap(find.byKey(const Key('login_to_register')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('register_page')), findsOneWidget);
    await expectReplacedTo(tester, reports, '/register?from=%2Fwatch%2F1');
  });

  testWidgets('TC188: login to forgot password keeps from and replaces the '
      'entry', (tester) async {
    final reports = await pumpLogin(tester);

    await tester.ensureVisible(find.byKey(const Key('login_forgot_password')));
    await tester.tap(find.byKey(const Key('login_forgot_password')));
    await tester.pumpAndSettle();

    await expectReplacedTo(
      tester,
      reports,
      '/forgot-password?from=%2Fwatch%2F1',
    );
  });
}
