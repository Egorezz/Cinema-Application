import 'dart:convert';

import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:cinema_app/features/auth/domain/repositories/recovery_marker_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesRecoveryMarkerRepositoryImpl
    implements RecoveryMarkerRepository {
  SharedPreferencesRecoveryMarkerRepositoryImpl(this._preferences);

  static const _key = 'auth.recovering_user_id';
  static const _userIdField = 'user_id';
  static const _startedAtField = 'started_at';

  final SharedPreferencesAsync _preferences;

  @override
  Future<RecoveryMarker?> read() async {
    final raw = await _preferences.getString(_key);
    if (raw == null) return null;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return RecoveryMarker(
      userId: json[_userIdField] as String,
      startedAt: DateTime.parse(json[_startedAtField] as String).toUtc(),
    );
  }

  @override
  Future<void> save(RecoveryMarker marker) => _preferences.setString(
    _key,
    jsonEncode({
      _userIdField: marker.userId,
      _startedAtField: marker.startedAt.toUtc().toIso8601String(),
    }),
  );

  @override
  Future<void> clear() => _preferences.remove(_key);
}
