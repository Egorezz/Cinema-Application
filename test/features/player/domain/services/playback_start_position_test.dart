import 'package:cinema_app/features/player/domain/services/playback_start_position.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const minute = Duration(minutes: 1);
  const hour = Duration(hours: 1);

  test('TC199: the start is taken once, after the old duration resets', () {
    final start = PlaybackStartPosition()
      ..request(minute, currentDuration: hour);

    expect(start.takeFor(hour), isNull);
    expect(start.takeFor(Duration.zero), isNull);
    expect(start.takeFor(hour), minute);
    expect(start.takeFor(hour), isNull);
  });

  test('TC200: a start past the end is dropped, a cancelled one is still '
      'requested, clear forgets it', () {
    final start = PlaybackStartPosition()
      ..request(hour, currentDuration: Duration.zero);

    expect(start.takeFor(minute), isNull);

    start
      ..request(minute, currentDuration: Duration.zero)
      ..cancelPending();

    expect(start.takeFor(hour), isNull);
    expect(start.requested, minute);

    start.clear();

    expect(start.requested, isNull);
  });
}
