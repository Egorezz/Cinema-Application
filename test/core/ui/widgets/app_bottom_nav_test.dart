import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/core/ui/widgets/app_bottom_nav.dart';
import 'package:cinema_app/core/ui/widgets/app_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget page(BuildContext context, GoRouterState state) => Scaffold(
    bottomNavigationBar: AppBottomNav.forScreen(context),
    body: CustomScrollView(
      slivers: [
        const AppSliverHeader(showSections: true),
        SliverToBoxAdapter(child: Text(state.uri.toString())),
      ],
    ),
  );

  Future<GoRouter> pumpAt(WidgetTester tester, double width) async {
    tester.view
      ..physicalSize = Size(width, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/titles?type=series',
      routes: [
        GoRoute(path: '/', builder: page),
        GoRoute(path: '/titles', builder: page),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('TC191: at 360 px the bottom bar replaces the header links and '
      'opens the tapped section', (tester) async {
    final router = await pumpAt(tester, 360);

    expect(find.byKey(const Key('nav_link_series')), findsNothing);
    expect(find.byKey(const Key('catalog_nav_menu')), findsNothing);
    expect(find.byKey(const Key('bottom_nav')), findsOneWidget);
    for (final name in ['home', 'movies', 'series']) {
      expect(find.byKey(Key('bottom_nav_$name')), findsOneWidget);
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('bottom_nav_series')),
        matching: find.byIcon(Icons.tv),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.home), findsNothing);

    await tester.tap(find.byKey(const Key('bottom_nav_home')));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/');
  });

  testWidgets('TC192: at 1024 px the page gets no bottom bar slot', (
    tester,
  ) async {
    await pumpAt(tester, 1024);

    expect(find.byKey(const Key('bottom_nav')), findsNothing);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
      isNull,
    );
  });
}
