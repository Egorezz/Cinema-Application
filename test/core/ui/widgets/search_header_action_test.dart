import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/core/ui/widgets/search_header_action.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('TC201: the search button opens /search', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: Center(child: SearchHeaderAction())),
        ),
        GoRoute(
          path: '/search',
          builder: (context, state) => const Text('search page'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    );

    await tester.tap(find.byKey(const Key('header_search')));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/search');
    expect(find.text('search page'), findsOneWidget);
  });
}
