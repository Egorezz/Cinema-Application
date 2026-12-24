import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/about/presentation/about/ui/widgets/about_credits.dart';
import 'package:cinema_app/features/about/presentation/about/ui/widgets/about_poster_wall.dart';
import 'package:cinema_app/features/about/presentation/about/ui/widgets/tmdb_attribution.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/auth_header_action.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../helpers/fake_app_locator.dart';

void main() {
  Future<void> pumpAbout(WidgetTester tester) async {
    await tester.pumpWidget(
      CinemaApp(
        locator: await const FakeAppLocator().create(),
        initialLocation: AppRoutes.about,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'TC1: /about shows the TMDB notice and logo outside the credits',
    (tester) async {
      await pumpAbout(tester);

      expect(find.byType(AboutCredits), findsOneWidget);
      expect(find.byType(TmdbAttribution, skipOffstage: false), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AboutCredits),
          matching: find.byType(TmdbAttribution, skipOffstage: false),
          skipOffstage: false,
        ),
        findsNothing,
      );
      expect(
        find.text(
          'This application uses TMDB and the TMDB APIs but is not endorsed, '
          'certified, or otherwise approved by TMDB.',
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image == const AssetImage(TmdbAttribution.logoAsset),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('TC2: the TMDB logo and all posters are bundled with the app', (
    tester,
  ) async {
    expect(AboutPosterWall.posters.toSet(), hasLength(16));

    for (final asset in [
      TmdbAttribution.logoAsset,
      ...AboutPosterWall.posters,
    ]) {
      final data = await tester.runAsync(() => rootBundle.load(asset));

      expect(data?.lengthInBytes, greaterThan(0), reason: asset);
    }
  });

  testWidgets('TC9: the first screen fits a phone with doubled text', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpAbout(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Перейти в каталог'), findsOneWidget);
  });

  testWidgets('TC16: the header has search and the account menu', (
    tester,
  ) async {
    await pumpAbout(tester);

    expect(find.byType(SearchHeaderAction), findsOneWidget);
    expect(find.byType(AuthHeaderAction), findsOneWidget);
  });

  testWidgets('TC4: the catalog button opens the titles page', (tester) async {
    await pumpAbout(tester);

    await tester.tap(find.text('Перейти в каталог'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('titles_page')), findsOneWidget);
  });
}
