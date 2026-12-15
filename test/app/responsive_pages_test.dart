import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/widgets/app_button.dart';
import 'package:cinema_app/core/ui/widgets/app_header.dart';
import 'package:cinema_app/core/ui/widgets/error_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_app_locator.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, String location, Size size) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CinemaApp(
        key: ValueKey(location),
        locator: await const FakeAppLocator().create(),
        initialLocation: location,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('TC21: home and about show the app header', (tester) async {
    await pumpAt(tester, AppRoutes.home, const Size(800, 600));
    expect(find.byType(AppSliverHeader), findsOneWidget);

    await pumpAt(tester, AppRoutes.about, const Size(800, 600));
    expect(find.byType(AppSliverHeader), findsOneWidget);
  });

  for (final size in const [Size(360, 800), Size(1920, 1080)]) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('TC13: pages use the kit without errors at $label', (
      tester,
    ) async {
      await pumpAt(tester, AppRoutes.home, size);
      expect(tester.takeException(), isNull);
      expect(find.byType(AppButton), findsNWidgets(size.width < 600 ? 2 : 4));

      await pumpAt(tester, AppRoutes.about, size);
      expect(tester.takeException(), isNull);
      expect(find.byType(AppButton), findsOneWidget);

      await pumpAt(tester, '/no-such-page', size);
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorView), findsOneWidget);
    });
  }
}
