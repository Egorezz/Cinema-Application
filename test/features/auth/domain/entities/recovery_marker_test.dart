import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10, 12);

  RecoveryMarker startedBefore(Duration age) =>
      RecoveryMarker(userId: 'a', tabId: 'tab-1', startedAt: now.subtract(age));

  test('TC123: a marker expires after 5 minutes or when dated in the '
      'future', () {
    expect(
      startedBefore(const Duration(minutes: 4, seconds: 59)).isExpiredAt(now),
      isFalse,
    );
    expect(
      startedBefore(const Duration(minutes: 5, seconds: 1)).isExpiredAt(now),
      isTrue,
    );
    expect(startedBefore(const Duration(seconds: -1)).isExpiredAt(now), isTrue);
  });
}
