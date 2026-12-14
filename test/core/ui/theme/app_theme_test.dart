import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/core/ui/widgets/app_header.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpTwoPages(WidgetTester tester, TargetPlatform platform) {
    debugDefaultTargetPlatformOverride = platform;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: CustomScrollView(
              slivers: [
                const AppSliverHeader(key: Key('page1_header')),
                SliverToBoxAdapter(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const Scaffold(
                          key: Key('page2'),
                          body: CustomScrollView(
                            slivers: [
                              AppSliverHeader(key: Key('page2_header')),
                            ],
                          ),
                        ),
                      ),
                    ),
                    child: const Text('go'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('TC23: plain AppBar picks up header colors from the theme', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(appBar: AppBar(title: const Text('x'))),
      ),
    );
    final material = tester.widget<Material>(
      find
          .descendant(of: find.byType(AppBar), matching: find.byType(Material))
          .first,
    );
    expect(material.color, AppColors.header);
    final context = tester.element(find.byType(AppBar));
    expect(Theme.of(context).appBarTheme.surfaceTintColor, Colors.transparent);
  });

  testWidgets('TC158: a pushed page replaces the previous one at once, '
      'without a transition wrapper', (tester) async {
    await pumpTwoPages(tester, TargetPlatform.windows);

    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('page2_header')), findsOneWidget);
    expect(find.byKey(const Key('page1_header')), findsNothing);
    expect(
      find.ancestor(
        of: find.byKey(const Key('page2')),
        matching: find.byWidgetPredicate(
          (w) =>
              w is SnapshotWidget ||
              w is FadeTransition ||
              w is ScaleTransition ||
              w is SlideTransition,
        ),
      ),
      findsNothing,
    );
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('TC160: on iOS a swipe from the left edge goes back', (
    tester,
  ) async {
    await pumpTwoPages(tester, TargetPlatform.iOS);
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page1_header')), findsNothing);

    await tester.dragFrom(const Offset(5, 300), const Offset(600, 0));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('page1_header')), findsOneWidget);
    expect(find.byKey(const Key('page2')), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });
}
