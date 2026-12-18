import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_season_menu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const menu = Key('menu');
  const firstItem = Key('season_item_1');

  Future<void> pumpMenu(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(800, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TitleSeasonMenu(
              key: menu,
              seasonNumbers: const [1, 2, 3, 4, 5, 6, 7],
              selected: 1,
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(menu));
    await tester.pumpAndSettle();
    expect(find.byKey(firstItem), findsOneWidget);
  }

  testWidgets('5.3-TC14: Esc closes the menu and returns focus to the pill, '
      'so Enter opens it again', (tester) async {
    await pumpMenu(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(firstItem), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byKey(firstItem), findsOneWidget);
  });

  testWidgets('5.3-TC15: resizing the window closes an open menu', (
    tester,
  ) async {
    await pumpMenu(tester);

    tester.view.physicalSize = const Size(600, 700);
    await tester.pumpAndSettle();

    expect(find.byKey(firstItem), findsNothing);
  });
}
