import 'package:cinema_app/features/player/presentation/player/ui/duration_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC11: formats m:ss below one hour and h:mm:ss from one hour', () {
    expect(Duration.zero.playerTime, '0:00');
    expect(const Duration(seconds: 65).playerTime, '1:05');
    expect(const Duration(seconds: 3725).playerTime, '1:02:05');
  });
}
