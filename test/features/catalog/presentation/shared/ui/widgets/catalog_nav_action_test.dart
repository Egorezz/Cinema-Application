import 'package:cinema_app/core/l10n/catalog_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/catalog/presentation/shared/ui/widgets/catalog_nav_action.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<GoRouter> pumpAction(WidgetTester tester, double width) async {
    tester.view
      ..physicalSize = Size(width, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, _) =>
              Scaffold(appBar: AppBar(actions: const [CatalogNavAction()])),
        ),
        GoRoute(
          path: AppRoutes.titles,
          builder: (context, _) => const Text('titles page'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    return router;
  }

  testWidgets('TC21: at 1024 px «Сериалы» opens /titles?type=series', (
    tester,
  ) async {
    final router = await pumpAction(tester, 1024);

    await tester.tap(find.byKey(const Key('catalog_nav_series')));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/titles?type=series');
  });

  testWidgets('TC22: at 360 px the menu opens /titles?type=movie', (
    tester,
  ) async {
    final router = await pumpAction(tester, 360);

    expect(find.byKey(const Key('catalog_nav_menu')), findsOneWidget);
    expect(find.byKey(const Key('catalog_nav_series')), findsNothing);

    await tester.tap(find.byKey(const Key('catalog_nav_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(CatalogStrings.movies));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/titles?type=movie');
  });
}
