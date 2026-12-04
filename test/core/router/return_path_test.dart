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

  test('TC62: withReturnTo adds only a safe return path', () {
    expect(withReturnTo('/login', '/watch/1'), '/login?from=%2Fwatch%2F1');
    expect(withReturnTo('/login', '//evil.com'), '/login');
    expect(withReturnTo('/login', null), '/login');
  });

  test('TC51: password recovery paths are never a return target', () {
    expect(safeReturnPath('/forgot-password'), isNull);
    expect(safeReturnPath('/reset-password'), isNull);
  });
}
