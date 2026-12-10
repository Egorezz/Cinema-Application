import 'package:cinema_app/features/auth/domain/entities/recovery_launch.dart';
import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:cinema_app/features/auth/domain/usecases/claim_recovery_launch.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_recovery_marker_repository.dart';
import '../../../../helpers/fixed_clock.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10, 12);

  late FakeRecoveryMarkerRepository markers;

  setUp(() => markers = FakeRecoveryMarkerRepository());

  Future<void> claim(String launch) => ClaimRecoveryLaunch(
    markers: markers,
    launch: RecoveryLaunch(Uri.parse(launch)),
    clock: FixedClock(now),
  )();

  group('TC138: a recovery launch claims a pending marker', () {
    test('(a) /reset-password?code=x saves a pending marker of this '
        'tab', () async {
      await claim('http://localhost:3000/reset-password?code=x');

      expect(
        markers.stored,
        RecoveryMarker(
          tabId: FakeRecoveryMarkerRepository.defaultTabId,
          startedAt: now,
        ),
      );
    });

    test('(b) / saves nothing', () async {
      await claim('http://localhost:3000/');

      expect(markers.writes, 0);
    });

    test('(c) a failing save does not throw', () async {
      markers.throwOnNextWrite = true;

      await expectLater(
        claim('http://localhost:3000/reset-password?code=x'),
        completes,
      );
    });
  });
}
