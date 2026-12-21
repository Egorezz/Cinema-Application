import 'package:cinema_app/core/router/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('5.6-TC1: startAtOf accepts only a canonical positive second count '
      'up to 999 999', () {
    expect(
      AppRoutes.startAtOf(const {'t': '120'}),
      const Duration(seconds: 120),
    );
    expect(
      AppRoutes.startAtOf(const {'t': '999999'}),
      const Duration(seconds: 999999),
    );
    expect(AppRoutes.startAtOf(const {}), isNull);
    for (final raw in const [
      '',
      '0',
      '012',
      '-5',
      '1.5',
      'abc',
      '1000000',
      '99999999999999999999',
    ]) {
      expect(AppRoutes.startAtOf({'t': raw}), isNull, reason: raw);
    }
  });
}
