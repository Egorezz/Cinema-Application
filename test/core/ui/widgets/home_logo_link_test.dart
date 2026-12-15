import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/widgets/home_logo_link.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('TC30: regression — the logo link goes home via the semantics '
      'tap action', (tester) async {
    final semantics = tester.ensureSemantics();
    final router = GoRouter(
      initialLocation: AppRoutes.login,
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => const SizedBox(key: Key('home')),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) =>
              const Scaffold(body: Center(child: HomeLogoLink())),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    tester.semantics.tap(find.semantics.byLabel(AppStrings.appTitle));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home')), findsOneWidget);
    semantics.dispose();
  });
}
