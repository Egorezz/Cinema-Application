import 'dart:async';

import 'package:cinema_app/core/router/stream_listenable.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC109: a stream error is not uncaught and later events still '
      'notify', () async {
    final controller = StreamController<int>.broadcast();
    final listenable = StreamListenable(controller.stream);
    var notified = 0;
    listenable.addListener(() => notified++);

    controller
      ..addError(StateError('offline refresh'))
      ..add(1);
    await pumpEventQueue();

    expect(notified, 1);
    listenable.dispose();
    await controller.close();
  });
}
