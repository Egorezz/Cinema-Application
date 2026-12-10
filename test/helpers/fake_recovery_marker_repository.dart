import 'dart:async';

import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:cinema_app/features/auth/domain/repositories/recovery_marker_repository.dart';

class FakeRecoveryMarkerRepository implements RecoveryMarkerRepository {
  FakeRecoveryMarkerRepository({
    RecoveryMarker? initial,
    String? initialShownUserId,
    this.tabId = defaultTabId,
  }) : stored = initial,
       shownUserId = initialShownUserId;

  static const defaultTabId = 'tab-1';

  @override
  final String tabId;

  final _changes = StreamController<RecoveryMarker?>.broadcast();

  RecoveryMarker? stored;
  String? shownUserId;
  int writes = 0;
  bool throwOnRead = false;
  bool throwOnShownRead = false;
  bool throwOnNextWrite = false;
  Completer<void>? _readHold;
  Completer<void>? _writeHold;

  Completer<void> holdRead() => _readHold = Completer<void>();

  Completer<void> holdNextWrite() => _writeHold = Completer<void>();

  void emitChange(RecoveryMarker? marker) {
    stored = marker;
    _changes.add(marker);
  }

  @override
  Future<RecoveryMarker?> read() async {
    final hold = _readHold;
    _readHold = null;
    if (hold != null) await hold.future;
    if (throwOnRead) throw StateError('marker read failed');
    return stored;
  }

  @override
  Future<void> save(RecoveryMarker marker) => _write(marker);

  @override
  Future<void> clear() => _write(null);

  @override
  Stream<RecoveryMarker?> changes() => _changes.stream;

  @override
  Future<String?> readShownUserId() async {
    if (throwOnShownRead) throw StateError('shown user read failed');
    return shownUserId;
  }

  @override
  Future<void> saveShownUserId(String? userId) async => shownUserId = userId;

  Future<void> _write(RecoveryMarker? value) async {
    writes++;
    final hold = _writeHold;
    _writeHold = null;
    if (hold != null) await hold.future;
    if (throwOnNextWrite) {
      throwOnNextWrite = false;
      throw StateError('marker write failed');
    }
    stored = value;
  }
}
