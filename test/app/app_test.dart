import 'package:cinema_app/app/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_app_locator.dart';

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
}
