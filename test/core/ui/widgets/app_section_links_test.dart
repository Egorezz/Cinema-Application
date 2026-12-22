import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/core/ui/widgets/app_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget page(GoRouterState state) => Scaffold(
    body: CustomScrollView(
      slivers: [
        const AppSliverHeader(
          showSections: true,
          actions: [SizedBox(width: 110, height: 40)],
        ),
        SliverToBoxAdapter(child: Text(state.uri.toString())),
      ],
    ),
  );

  testWidgets('TC190: at 600 px the header shows section links, highlights '
      'the current one and opens the tapped section', (tester) async {
    tester.view
      ..physicalSize = const Size(600, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/titles?type=series',
      routes: [
        GoRoute(path: '/', builder: (context, state) => page(state)),
        GoRoute(path: '/titles', builder: (context, state) => page(state)),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    );
    await tester.pumpAndSettle();

    for (final name in ['home', 'movies', 'series']) {
      expect(find.byKey(Key('nav_link_$name')), findsOneWidget);
    }
    final activeBar = find.byKey(const Key('nav_link_active_bar'));
    expect(activeBar, findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('nav_link_series')),
        matching: activeBar,
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('nav_link_movies')));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/titles?type=movie');
    expect(
      find.descendant(
        of: find.byKey(const Key('nav_link_movies')),
        matching: activeBar,
      ),
      findsOneWidget,
    );
  });
}
