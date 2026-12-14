import 'dart:developer';

import 'package:cinema_app/core/utils/clock.dart';
import 'package:cinema_app/features/auth/domain/entities/recovery_launch.dart';
import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:cinema_app/features/auth/domain/repositories/recovery_marker_repository.dart';

class ClaimRecoveryLaunch {
  const ClaimRecoveryLaunch({
    required this._markers,
    required this._launch,
    required this._clock,
  });

  final RecoveryMarkerRepository _markers;
  final RecoveryLaunch _launch;
  final Clock _clock;

  Future<void> call() async {
    if (!_launch.isRecoveryLink) return;
    try {
      await _markers.save(
        RecoveryMarker(tabId: _markers.tabId, startedAt: _clock.now()),
      );
    } on Object catch (error, stackTrace) {
      log(
        'pending recovery marker write failed',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
