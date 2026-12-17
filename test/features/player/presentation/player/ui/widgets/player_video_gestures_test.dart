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
  late List<SeekDirection> doubleTaps;

  Future<void> pumpGestures(WidgetTester tester) async {
    touchTaps = 0;
    pointerTaps = 0;
    doubleTaps = [];
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerVideoGestures(
          onTouchTap: () => touchTaps++,
          onPointerTap: () => pointerTaps++,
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
      'timeout, mouse clicks fire onPointerTap at once and a mouse double '
      'click never seeks', (tester) async {
    await pumpGestures(tester);

    await tester.tapAt(leftQuarter);
    await tester.pump();

    expect(touchTaps, 0);

    await tester.pump(kDoubleTapTimeout);

    expect(touchTaps, 1);
    expect(pointerTaps, 0);

    await tester.tapAt(rightQuarter, kind: PointerDeviceKind.mouse);

    expect(pointerTaps, 1);

    await doubleTapAt(tester, rightQuarter, PointerDeviceKind.mouse);
    await tester.pump(kDoubleTapTimeout);

    expect(pointerTaps, 3);
    expect(touchTaps, 1);
    expect(doubleTaps, isEmpty);
  });
}
