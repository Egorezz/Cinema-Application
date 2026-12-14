import 'package:cinema_app/features/catalog/presentation/home/ui/home_carousel_item.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/widgets/home_carousel.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const prev = Key('carousel_prev');
  const next = Key('carousel_next');

  final items = [
    for (var i = 0; i < 20; i++)
      HomeCarouselItem(key: Key('item_$i'), title: 'Тайтл $i', onTap: () {}),
  ];

  Future<void> pumpCarousel(
    WidgetTester tester,
    double width, {
    int count = 20,
  }) async {
    tester.view
      ..physicalSize = Size(width, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeCarousel(
            key: ValueKey((width, count)),
            title: 'Ряд',
            items: items.take(count).toList(),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  ScrollPosition rowPosition(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byType(HomeCarousel),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  testWidgets('TC12: desktop header arrows are disabled at the row edges, '
      'scroll by 80 % of the viewport and hide when nothing overflows', (
    tester,
  ) async {
    bool enabled(Key key) =>
        tester.widget<IconButton>(find.byKey(key)).onPressed != null;

    await pumpCarousel(tester, 1280);

    expect(enabled(prev), isFalse);
    expect(enabled(next), isTrue);

    await tester.tap(find.byKey(next));
    await tester.pumpAndSettle();

    final position = rowPosition(tester);
    expect(position.pixels, closeTo(position.viewportDimension * 0.8, 0.5));
    expect(enabled(prev), isTrue);

    position.jumpTo(position.maxScrollExtent);
    await tester.pump();

    expect(enabled(next), isFalse);
    expect(enabled(prev), isTrue);

    await pumpCarousel(tester, 1280, count: 3);

    expect(find.byKey(prev), findsNothing);
    expect(find.byKey(next), findsNothing);

    await pumpCarousel(tester, 390);
    rowPosition(tester).jumpTo(200);
    await tester.pump();

    expect(find.byKey(next), findsNothing);
    expect(find.byKey(prev), findsNothing);
  });

  testWidgets('TC13: mouse drag and Shift + wheel scroll the row, the plain '
      'wheel does not', (tester) async {
    await pumpCarousel(tester, 1280);
    final center = tester.getCenter(find.byKey(const Key('item_2')));

    await tester.dragFrom(
      center,
      const Offset(-300, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    final afterDrag = rowPosition(tester).pixels;
    expect(afterDrag, greaterThan(0));

    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(center));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 120)));
    await tester.pump();
    expect(rowPosition(tester).pixels, afterDrag);

    await simulateKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 120)));
    await tester.pump();
    await simulateKeyUpEvent(LogicalKeyboardKey.shiftLeft);

    expect(rowPosition(tester).pixels, greaterThan(afterDrag));
  });
}
