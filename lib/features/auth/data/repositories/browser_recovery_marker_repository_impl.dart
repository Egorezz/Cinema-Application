import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:js_interop';
import 'dart:math' show Random;

import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:cinema_app/features/auth/domain/repositories/recovery_marker_repository.dart';
import 'package:web/web.dart';

class PlatformRecoveryMarkerRepositoryImpl implements RecoveryMarkerRepository {
  PlatformRecoveryMarkerRepositoryImpl();

  static const _markerKey = 'cinema.auth.recovery_marker';
  static const _tabIdKey = 'cinema.auth.tab_id';
  static const _shownUserIdKey = 'cinema.auth.shown_user_id';
  static const _userIdField = 'user_id';
  static const _tabIdField = 'tab_id';
  static const _startedAtField = 'started_at';
  static const _keptField = 'kept';

  String? _tabId;

  @override
  String get tabId => _tabId ??= _loadTabId();

  @override
  Future<RecoveryMarker?> read() async =>
      _decode(window.localStorage.getItem(_markerKey));

  @override
  Future<void> save(RecoveryMarker marker) async =>
      window.localStorage.setItem(_markerKey, _encode(marker));

  @override
  Future<void> clear() async => window.localStorage.removeItem(_markerKey);

  @override
  Stream<RecoveryMarker?> changes() => EventStreamProviders.storageEvent
      .forTarget(window)
      .where(_isMarkerEvent)
      .map((event) => _tryDecode(event.newValue))
      .where((result) => result.valid)
      .map((result) => result.marker);

  @override
  Future<String?> readShownUserId() async =>
      window.sessionStorage.getItem(_shownUserIdKey);

  @override
  Future<void> saveShownUserId(String? userId) async {
    if (userId == null) {
      window.sessionStorage.removeItem(_shownUserIdKey);
    } else {
      window.sessionStorage.setItem(_shownUserIdKey, userId);
    }
  }

  String _loadTabId() {
    final stored = window.sessionStorage.getItem(_tabIdKey);
    if (stored != null && stored.isNotEmpty) return stored;
    final random = Random.secure();
    final generated = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    window.sessionStorage.setItem(_tabIdKey, generated);
    return generated;
  }

  bool _isMarkerEvent(StorageEvent event) {
    if (event.key != _markerKey) return false;
    final area = event.storageArea;
    return area != null && area.strictEquals(window.localStorage).toDart;
  }

  _DecodedMarker _tryDecode(String? raw) {
    try {
      return _DecodedMarker(_decode(raw), valid: true);
    } on Object catch (error, stackTrace) {
      log(
        'recovery marker change skipped',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      );
      return const _DecodedMarker(null, valid: false);
    }
  }

  RecoveryMarker? _decode(String? raw) {
    if (raw == null) return null;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return RecoveryMarker(
      userId: json[_userIdField] as String?,
      tabId: json[_tabIdField] as String,
      startedAt: DateTime.parse(json[_startedAtField] as String).toUtc(),
      kept: json[_keptField] as bool? ?? false,
    );
  }

  String _encode(RecoveryMarker marker) => jsonEncode({
    _userIdField: marker.userId,
    _tabIdField: marker.tabId,
    _startedAtField: marker.startedAt.toUtc().toIso8601String(),
    _keptField: marker.kept,
  });
}

class _DecodedMarker {
  const _DecodedMarker(this.marker, {required this.valid});

  final RecoveryMarker? marker;
  final bool valid;
}
