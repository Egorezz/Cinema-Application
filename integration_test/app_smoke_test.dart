import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('TC4: real main() boots in Chrome with path URLs (no #)', (
    tester,
  ) async {
    await app.main();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home_page')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text(AppStrings.aboutLink),
      500,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('home_scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.aboutLink));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('about_page')), findsOneWidget);
    expect(Uri.base.path, '/about');
    expect(Uri.base.toString(), isNot(contains('#')));
  });
}
