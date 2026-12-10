import 'dart:async';

import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:cinema_app/features/auth/domain/repositories/recovery_marker_repository.dart';

class FakeRecoveryMarkerRepository implements RecoveryMarkerRepository {
  FakeRecoveryMarkerRepository({RecoveryMarker? initial}) : stored = initial;

  RecoveryMarker? stored;
  int writes = 0;
  bool throwOnRead = false;
  bool throwOnNextWrite = false;
  Completer<void>? _readHold;
  Completer<void>? _writeHold;

  Completer<void> holdRead() => _readHold = Completer<void>();

  Completer<void> holdNextWrite() => _writeHold = Completer<void>();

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
