import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_video_gestures.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/seek_direction.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const leftQuarter = Offset(200, 300);
  const rightQuarter = Offset(600, 300);
  const betweenTaps = Duration(milliseconds: 100);

  late int touchTaps;
  late int pointerTaps;
  late int pointerDoubleTaps;
  late List<SeekDirection> doubleTaps;

  Future<void> pumpGestures(WidgetTester tester) async {
    touchTaps = 0;
    pointerTaps = 0;
    pointerDoubleTaps = 0;
    doubleTaps = [];
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerVideoGestures(
          onTouchTap: () => touchTaps++,
          onPointerTap: () => pointerTaps++,
          onPointerDoubleTap: () => pointerDoubleTaps++,
          onDoubleTap: doubleTaps.add,
        ),
      ),
    );
  }

  Future<void> doubleTapAt(
    WidgetTester tester,
    Offset position,
    PointerDeviceKind kind,
  ) async {
    await tester.tapAt(position, kind: kind);
    await tester.pump(betweenTaps);
    await tester.tapAt(position, kind: kind);
  }

  testWidgets('TC31: touch double-tap on the left half seeks backward, on the '
      'right half forward, without a tap', (tester) async {
    await pumpGestures(tester);

    await doubleTapAt(tester, leftQuarter, PointerDeviceKind.touch);
    await tester.pump(kDoubleTapTimeout);

    expect(doubleTaps, [SeekDirection.backward]);

    await doubleTapAt(tester, rightQuarter, PointerDeviceKind.touch);
    await tester.pump(kDoubleTapTimeout);

    expect(doubleTaps, [SeekDirection.backward, SeekDirection.forward]);
    expect(touchTaps, 0);
    expect(pointerTaps, 0);
  });

  testWidgets('TC32: a touch tap fires onTouchTap after the double-tap '
      'timeout', (tester) async {
    await pumpGestures(tester);

    await tester.tapAt(leftQuarter);
    await tester.pump();

    expect(touchTaps, 0);

    await tester.pump(kDoubleTapTimeout);

    expect(touchTaps, 1);
    expect(pointerTaps, 0);
    expect(pointerDoubleTaps, 0);
  });

  testWidgets('TC163: without a double-click handler a mouse click fires '
      'onPointerTap at once', (tester) async {
    pointerTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerVideoGestures(
          onTouchTap: () {},
          onPointerTap: () => pointerTaps++,
          onDoubleTap: (_) {},
        ),
      ),
    );

    await tester.tapAt(leftQuarter, kind: PointerDeviceKind.mouse);

    expect(pointerTaps, 1);
  });

  testWidgets('TC59: a mouse click fires onPointerTap after the double-tap '
      'timeout, a quick second click only onPointerDoubleTap, slow clicks '
      'two taps', (tester) async {
    await pumpGestures(tester);

    await tester.tapAt(leftQuarter, kind: PointerDeviceKind.mouse);

    expect(pointerTaps, 0);

    await tester.pump(kDoubleTapTimeout);

    expect(pointerTaps, 1);
    expect(pointerDoubleTaps, 0);

    await doubleTapAt(tester, leftQuarter, PointerDeviceKind.mouse);
    await tester.pump(const Duration(seconds: 1));

    expect(pointerTaps, 1);
    expect(pointerDoubleTaps, 1);

    await tester.tapAt(leftQuarter, kind: PointerDeviceKind.mouse);
    await tester.pump(kDoubleTapTimeout * 2);
    await tester.tapAt(leftQuarter, kind: PointerDeviceKind.mouse);
    await tester.pump(kDoubleTapTimeout);

    expect(pointerTaps, 3);
    expect(pointerDoubleTaps, 1);
    expect(doubleTaps, isEmpty);
  });
}
