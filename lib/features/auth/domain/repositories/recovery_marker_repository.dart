import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';

abstract interface class RecoveryMarkerRepository {
  Future<RecoveryMarker?> read();

  Future<void> save(RecoveryMarker marker);

  Future<void> clear();
}
