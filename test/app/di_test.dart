import 'package:cinema_app/app/di.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC58: only /reset-password with a code is a recovery landing', () {
    expect(
      isRecoveryLanding(
        Uri.parse('http://localhost:3000/reset-password?code=x'),
      ),
      isTrue,
    );
    expect(
      isRecoveryLanding(Uri.parse('http://localhost:3000/reset-password')),
      isFalse,
    );
    expect(
      isRecoveryLanding(Uri.parse('http://localhost:3000/?code=x')),
      isFalse,
    );
  });
}
