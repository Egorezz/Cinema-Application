import 'package:cinema_app/features/player/data/engine/preview_frame_fit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC250: the frame fills the box only when at most 15 % is cropped', () {
    const expected = {
      (320, 184): PreviewFrameFit.cover,
      (1000, 500): PreviewFrameFit.cover,
      (640, 480): PreviewFrameFit.contain,
      (1680, 750): PreviewFrameFit.contain,
      (1920, 800): PreviewFrameFit.contain,
      (720, 1280): PreviewFrameFit.contain,
      (0, 0): PreviewFrameFit.contain,
    };

    final actual = {
      for (final (width, height) in expected.keys)
        (width, height): PreviewFrameFit.fromVideoSize(width, height),
    };

    expect(actual, expected);
  });
}
