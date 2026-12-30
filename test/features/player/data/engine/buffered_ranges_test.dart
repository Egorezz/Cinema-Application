import 'package:cinema_app/features/player/data/engine/buffered_ranges.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const segment = (start: 0.0, end: 4.319);

  test('TC257: a target in the gap before a loaded range moves just inside '
      'the range', () {
    const ranges = BufferedRanges([(start: 1.89, end: 4.29)]);

    expect(ranges.gapExit(0, segment: segment), closeTo(1.94, 0.001));
    expect(ranges.gapExit(1, segment: segment), closeTo(1.94, 0.001));
  });

  test('TC257: a target stays when it is buffered, its segment is not loaded, '
      'nothing follows it or the jump is over 3 s', () {
    const loaded = BufferedRanges([(start: 1.89, end: 4.29)]);
    const nextOnly = BufferedRanges([(start: 4.29, end: 9.09)]);
    const farStart = BufferedRanges([(start: 3.5, end: 4.29)]);

    expect(loaded.gapExit(2, segment: segment), isNull);
    expect(loaded.gapExit(4.3, segment: segment), isNull);
    expect(nextOnly.gapExit(3, segment: segment), isNull);
    expect(farStart.gapExit(0, segment: segment), isNull);
    expect(const BufferedRanges([]).gapExit(0, segment: segment), isNull);
  });
}
