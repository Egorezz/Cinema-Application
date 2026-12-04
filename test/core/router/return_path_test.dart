import 'package:cinema_app/core/router/return_path.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC7: only internal non-auth paths are kept', () {
    expect(safeReturnPath('/watch/1?t=30'), '/watch/1?t=30');
    for (final from in const [
      null,
      '',
      'watch/1',
      '//evil.com',
      r'/\evil.com',
      'https://evil.com/x',
      '/login',
      '/register?x=1',
    ]) {
      expect(safeReturnPath(from), isNull, reason: '$from');
    }
  });
}
