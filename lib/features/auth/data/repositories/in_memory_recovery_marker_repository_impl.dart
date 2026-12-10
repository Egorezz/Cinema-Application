import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:cinema_app/features/auth/domain/repositories/recovery_marker_repository.dart';

class PlatformRecoveryMarkerRepositoryImpl implements RecoveryMarkerRepository {
  PlatformRecoveryMarkerRepositoryImpl();

  RecoveryMarker? _marker;
  String? _shownUserId;

  @override
  String get tabId => 'local';

  @override
  Future<RecoveryMarker?> read() async => _marker;

  @override
  Future<void> save(RecoveryMarker marker) async => _marker = marker;

  @override
  Future<void> clear() async => _marker = null;

  @override
  Stream<RecoveryMarker?> changes() => const Stream.empty();

  @override
  Future<String?> readShownUserId() async => _shownUserId;

  @override
  Future<void> saveShownUserId(String? userId) async => _shownUserId = userId;
}
