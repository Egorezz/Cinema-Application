import 'dart:async';
import 'dart:developer';

import 'package:cinema_app/core/utils/clock.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/recovery_marker.dart';
import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/recovery_marker_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/resolve_user_access.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_password_recovery.dart';

class SessionRepositoryImpl implements SessionRepository {
  SessionRepositoryImpl({
    required this._authRepository,
    required this._resolveUserAccess,
    required this._watchPasswordRecovery,
    required this._recoveryMarker,
    required this._clock,
  });

  final AuthRepository _authRepository;
  final ResolveUserAccess _resolveUserAccess;
  final WatchPasswordRecovery _watchPasswordRecovery;
  final RecoveryMarkerRepository _recoveryMarker;
  final Clock _clock;
  final _controller = StreamController<UserSession>.broadcast();
  final _movedAwayController = StreamController<void>.broadcast();
  StreamSubscription<AuthUser?>? _authSubscription;
  StreamSubscription<AuthUser>? _recoverySubscription;
  StreamSubscription<RecoveryMarker?>? _markerSubscription;
  UserSession _current = const UserSession.guest();
  UserSession _published = const UserSession.guest();
  int _generation = 0;
  AuthUser? _pendingUser;
  Completer<void>? _settling;
  String? _recoveringUserId;
  DateTime? _recoveringSince;
  String? _expiredRecoveryUserId;
  bool _ownPending = false;
  bool _kept = false;
  RecoveryMarker? _foreignMarker;
  String? _maskedUserId;
  String? _shownUserId;
  int _recoveryEpoch = 0;
  int _markerChangeEpoch = 0;
  RecoveryMarker? _persistedMarker;
  bool _persistedMarkerKnown = false;
  bool _markerDirty = false;
  bool _markerWriteQueued = false;
  Future<void> _markerWrite = Future<void>.value();
  bool _movedAwayPending = false;
  bool _restoreStarted = false;
  bool _disposed = false;

  @override
  UserSession get current => _published;

  @override
  Stream<UserSession> changes() => _controller.stream;

  @override
  Stream<void> recoveryMovedAway() => _movedAwayController.stream;

  @override
  bool get recoveryMovedAwayPending => _movedAwayPending;

  @override
  void acknowledgeRecoveryMovedAway() => _movedAwayPending = false;

  @override
  Future<void> restore() async {
    if (_restoreStarted || _disposed) return;
    _restoreStarted = true;
    _markerSubscription = _recoveryMarker.changes().listen(
      _onMarkerChange,
      onError: (Object error, StackTrace stackTrace) => log(
        'recovery marker change failed',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      ),
    );
    _recoverySubscription = _watchPasswordRecovery().listen(
      _onRecovery,
      onError: _addError,
    );
    await _readShownUserId();
    await _readMarker();
    if (_disposed) return;
    _authSubscription = _authRepository.authStateChanges().listen(
      (user) => unawaited(_onUserGuarded(user)),
      onError: _addError,
    );
    unawaited(_onUserGuarded(_authRepository.currentUser));
    final settling = _settling;
    if (settling != null) await settling.future;
    if (_disposed) return;
    _settleMarkers();
    final expiredUserId = _expiredRecoveryUserId;
    _expiredRecoveryUserId = null;
    if (expiredUserId != null && _current.user?.id == expiredUserId) {
      if (_kept) {
        finishPasswordRecovery();
      } else {
        await _signOutExpiredRecovery(expiredUserId);
        if (_disposed) return;
      }
    }
    _syncMarker();
    await _markerWrite;
  }

  @override
  void finishPasswordRecovery() {
    if (_disposed) return;
    _clearRecovery();
    final user = _current.user;
    if (!_current.recoveringPassword || user == null) return;
    _set(UserSession.signedIn(user, access: _current.access));
  }

  @override
  Future<void> cancelPasswordRecovery() async {
    if (_disposed) return;
    if (_recoveringUserId != null && _kept) {
      finishPasswordRecovery();
      return;
    }
    await _authRepository.signOut();
  }

  @override
  Future<void> markSignedInHere() async {
    if (_disposed) return;
    _maskedUserId = null;
    _shownUserId = _authRepository.currentUser?.id ?? _current.user?.id;
    _republish();
  }

  Future<void> dispose() async {
    _disposed = true;
    _generation++;
    _clearPending();
    await _authSubscription?.cancel();
    await _recoverySubscription?.cancel();
    await _markerSubscription?.cancel();
    await _markerWrite;
    await _controller.close();
    await _movedAwayController.close();
  }

  bool get _isOwner => _recoveringUserId != null || _ownPending;

  Future<void> _readShownUserId() async {
    try {
      _shownUserId = await _recoveryMarker.readShownUserId();
    } on Object catch (error, stackTrace) {
      log(
        'shown user read failed',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _readMarker() async {
    final recoveryEpochAtStart = _recoveryEpoch;
    final changeEpochAtStart = _markerChangeEpoch;
    RecoveryMarker? marker;
    try {
      marker = await _recoveryMarker.read();
    } on Object catch (error, stackTrace) {
      log(
        'recovery marker read failed',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    if (_recoveryEpoch != recoveryEpochAtStart ||
        _markerChangeEpoch != changeEpochAtStart) {
      return;
    }
    _persistedMarker = marker;
    _persistedMarkerKnown = true;
    if (marker == null) return;
    if (marker.tabId != _recoveryMarker.tabId) {
      _foreignMarker = marker;
      return;
    }
    _kept = marker.kept;
    if (marker.isPending) {
      _ownPending = true;
      return;
    }
    _recoveringUserId = marker.userId;
    _recoveringSince = marker.startedAt;
    if (marker.isExpiredAt(_clock.now())) {
      _expiredRecoveryUserId = marker.userId;
    }
  }

  void _settleMarkers() {
    final userId = _current.user?.id;
    if (_ownPending) {
      _ownPending = false;
      _syncMarker();
    }
    final foreign = _foreignMarker;
    if (foreign != null &&
        !foreign.isPending &&
        (userId == null || userId != foreign.userId)) {
      _foreignMarker = null;
      _persistedMarker = null;
      _persistedMarkerKnown = true;
      _enqueueWrite(null);
    }
  }

  Future<void> _signOutExpiredRecovery(String expiredUserId) async {
    final generation = _generation;
    try {
      await _authRepository.signOut();
    } on Object catch (error, stackTrace) {
      log(
        'expired recovery sign-out failed',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    if (_disposed) return;
    if (generation != _generation || _current.user?.id != expiredUserId) {
      return;
    }
    _generation++;
    _clearPending();
    _clearRecovery();
    _set(const UserSession.guest());
  }

  Future<void> _onUserGuarded(AuthUser? user) async {
    final handling = _onUser(user);
    final generation = _generation;
    try {
      await handling;
    } on Object catch (error, stackTrace) {
      if (generation == _generation) _clearPending();
      _addError(error, stackTrace);
    }
  }

  Future<void> _onUser(AuthUser? user) async {
    if (user == null) {
      _generation++;
      _maskedUserId = null;
      _clearPending();
      _clearRecovery();
      _set(const UserSession.guest());
      return;
    }
    if (user.id == _pendingUser?.id) {
      _pendingUser = user;
      return;
    }
    if (user.id == _current.user?.id) {
      _generation++;
      _clearPending();
      _set(
        UserSession.signedIn(
          user,
          access: _current.access,
          recoveringPassword: user.id == _recoveringUserId,
        ),
      );
      return;
    }
    final generation = ++_generation;
    _maskedUserId = null;
    _pendingUser = user;
    _settling ??= Completer<void>();
    if (_current.isSignedIn) _set(const UserSession.guest());
    final access = await _resolveUserAccess();
    if (generation != _generation) return;
    final latest = _pendingUser;
    _clearPending();
    if (latest == null) return;
    if (latest.id != _recoveringUserId) _clearRecovery();
    _set(
      UserSession.signedIn(
        latest,
        access: access,
        recoveringPassword: latest.id == _recoveringUserId,
      ),
    );
  }

  void _onRecovery(AuthUser user) {
    if (_disposed) return;
    _recoveryEpoch++;
    _recoveringUserId = user.id;
    _recoveringSince = _clock.now();
    _foreignMarker = null;
    _maskedUserId = null;
    if (!_ownPending) _kept = false;
    _ownPending = false;
    _syncMarker();
    final current = _current.user;
    if (current == null || current.id != user.id) return;
    _set(
      UserSession.signedIn(
        current,
        access: _current.access,
        recoveringPassword: true,
      ),
    );
  }

  void _onMarkerChange(RecoveryMarker? marker) {
    if (_disposed) return;
    _markerChangeEpoch++;
    _persistedMarker = marker;
    _persistedMarkerKnown = true;
    _markerDirty = false;
    if (marker == null) {
      _foreignMarker = null;
      if (_recoveringUserId != null) _syncMarker();
      return;
    }
    if (marker.tabId == _recoveryMarker.tabId) {
      _kept = marker.kept;
      return;
    }
    if (_isOwner && marker.isPending) return;
    _foreignMarker = marker;
    if (!_isOwner) {
      _republish();
      return;
    }
    _recoveringUserId = null;
    _recoveringSince = null;
    _ownPending = false;
    _kept = false;
    _maskedUserId = _current.user?.id;
    _movedAwayPending = true;
    _movedAwayController.add(null);
    final user = _current.user;
    _set(
      user == null
          ? const UserSession.guest()
          : UserSession.signedIn(user, access: _current.access),
    );
  }

  void _clearRecovery() {
    _recoveringUserId = null;
    _recoveringSince = null;
    _syncMarker();
  }

  RecoveryMarker? get _desiredMarker {
    final userId = _recoveringUserId;
    final startedAt = _recoveringSince;
    if (userId != null && startedAt != null) {
      return RecoveryMarker(
        userId: userId,
        tabId: _recoveryMarker.tabId,
        startedAt: startedAt,
        kept: _kept,
      );
    }
    if (_ownPending) return _persistedMarker;
    return null;
  }

  bool _mayWrite(RecoveryMarker? desired) {
    if (!_persistedMarkerKnown) return _isOwner;
    final persisted = _persistedMarker;
    if (desired == null &&
        persisted != null &&
        persisted.tabId != _recoveryMarker.tabId) {
      return false;
    }
    return persisted != desired || _markerDirty;
  }

  void _clearPending() {
    _pendingUser = null;
    final settling = _settling;
    _settling = null;
    if (settling != null && !settling.isCompleted) settling.complete();
  }

  void _syncMarker() {
    if (_disposed || _markerWriteQueued) return;
    if (!_mayWrite(_desiredMarker)) return;
    _markerWriteQueued = true;
    _markerWrite = _markerWrite.then((_) => _writeMarker());
  }

  Future<void> _writeMarker() async {
    _markerWriteQueued = false;
    if (_disposed) return;
    final value = _desiredMarker;
    if (!_mayWrite(value)) return;
    try {
      if (value == null) {
        await _recoveryMarker.clear();
      } else {
        await _recoveryMarker.save(value);
      }
      _persistedMarker = value;
      _persistedMarkerKnown = true;
      _markerDirty = false;
    } on Object catch (error, stackTrace) {
      _markerDirty = true;
      log(
        'recovery marker write failed',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    _syncMarker();
  }

  void _enqueueWrite(RecoveryMarker? value) {
    _markerWrite = _markerWrite.then((_) async {
      if (_disposed) return;
      try {
        if (value == null) {
          await _recoveryMarker.clear();
        } else {
          await _recoveryMarker.save(value);
        }
      } on Object catch (error, stackTrace) {
        log(
          'recovery marker write failed',
          name: 'auth',
          error: error,
          stackTrace: stackTrace,
        );
      }
    });
  }

  bool _masked(UserSession session) {
    final user = session.user;
    if (user == null || session.recoveringPassword) return false;
    if (user.id == _maskedUserId) return true;
    return user.id != _shownUserId && _foreignMarkerMasks(user.id);
  }

  bool _foreignMarkerMasks(String userId) {
    final marker = _foreignMarker;
    if (marker == null) return false;
    if (marker.userId == userId) return true;
    return marker.isPending && !marker.isExpiredAt(_clock.now());
  }

  void _republish() => _set(_current);

  void _set(UserSession session) {
    if (_disposed) return;
    if (_markerDirty) _syncMarker();
    _current = session;
    final masked = _masked(session);
    if (masked) _maskedUserId = session.user?.id;
    _publish(masked ? const UserSession.guest() : session);
    _keepForeignMarker();
  }

  void _publish(UserSession session) {
    if (session == _published) return;
    _published = session;
    _controller.add(session);
    final user = session.user;
    final shown = user != null && !session.recoveringPassword ? user.id : null;
    _shownUserId = shown;
    unawaited(_saveShownUserId(shown));
  }

  Future<void> _saveShownUserId(String? userId) async {
    try {
      await _recoveryMarker.saveShownUserId(userId);
    } on Object catch (error, stackTrace) {
      log(
        'shown user write failed',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void _keepForeignMarker() {
    final marker = _foreignMarker;
    final user = _published.user;
    if (marker == null || marker.kept || user == null) return;
    if (_published.recoveringPassword) return;
    if (!marker.isPending && marker.userId != user.id) return;
    final kept = marker.copyWith(kept: true);
    _foreignMarker = kept;
    _persistedMarker = kept;
    _persistedMarkerKnown = true;
    _enqueueWrite(kept);
  }

  void _addError(Object error, StackTrace stackTrace) {
    if (_disposed) return;
    _controller.addError(error, stackTrace);
  }
}
