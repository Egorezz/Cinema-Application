import 'package:cinema_app/core/ui/widgets/content_container.dart';
import 'package:cinema_app/core/ui/widgets/responsive_sliver_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const itemCount = 12;

  Future<int> firstRowCount(WidgetTester tester, double width) async {
    tester.view
      ..physicalSize = Size(width, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: CustomScrollView(
          slivers: [
            ResponsiveSliverGrid(
              itemCount: itemCount,
              itemBuilder: (context, index) =>
                  ColoredBox(key: Key('item_$index'), color: Colors.grey),
            ),
          ],
        ),
      ),
    );

    final firstDy = tester.getTopLeft(find.byKey(const Key('item_0'))).dy;
    var count = 0;
    for (var i = 0; i < itemCount; i++) {
      final finder = find.byKey(Key('item_$i'));
      if (finder.evaluate().isEmpty) continue;
      if (tester.getTopLeft(finder).dy == firstDy) count++;
    }
    return count;
  }

  testWidgets('TC20: first row has 2 / 4 / 6 cells at 360 / 800 / 1920 and '
      'the content is centered at 1920', (tester) async {
    expect(await firstRowCount(tester, 360), 2);
    expect(await firstRowCount(tester, 800), 4);
    expect(await firstRowCount(tester, 1920), 6);

    final context = tester.element(find.byKey(const Key('item_0')));
    expect(
      tester.getTopLeft(find.byKey(const Key('item_0'))).dx,
      ContentContainer.horizontalInsetsFor(context, 1920),
    );
  });
}
