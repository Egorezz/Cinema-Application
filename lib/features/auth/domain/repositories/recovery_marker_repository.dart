import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';

abstract interface class RecoveryMarkerRepository {
  String get tabId;

  Future<RecoveryMarker?> read();

  Future<void> save(RecoveryMarker marker);

  Future<void> clear();

  Stream<RecoveryMarker?> changes();

  Future<String?> readShownUserId();

  Future<void> saveShownUserId(String? userId);
}
