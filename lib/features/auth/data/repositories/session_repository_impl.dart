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
  StreamSubscription<AuthUser?>? _authSubscription;
  StreamSubscription<AuthUser>? _recoverySubscription;
  UserSession _current = const UserSession.guest();
  int _generation = 0;
  AuthUser? _pendingUser;
  Completer<void>? _settling;
  String? _recoveringUserId;
  DateTime? _recoveringSince;
  String? _expiredRecoveryUserId;
  int _recoveryEpoch = 0;
  RecoveryMarker? _persistedMarker;
  bool _persistedMarkerKnown = false;
  bool _markerDirty = false;
  bool _markerWriteQueued = false;
  Future<void> _markerWrite = Future<void>.value();
  bool _restoreStarted = false;
  bool _disposed = false;

  @override
  UserSession get current => _current;

  @override
  Stream<UserSession> changes() => _controller.stream;

  @override
  Future<void> restore() async {
    if (_restoreStarted || _disposed) return;
    _restoreStarted = true;
    _recoverySubscription = _watchPasswordRecovery().listen(
      _onRecovery,
      onError: _addError,
    );
    await _readMarker();
    if (_disposed) return;
    _authSubscription = _authRepository.authStateChanges().listen(
      (user) => unawaited(_onUserGuarded(user)),
      onError: _addError,
    );
    unawaited(_onUserGuarded(_authRepository.currentUser));
    final settling = _settling;
    if (settling != null) await settling.future;
    final expiredUserId = _expiredRecoveryUserId;
    _expiredRecoveryUserId = null;
    if (!_disposed &&
        expiredUserId != null &&
        _current.user?.id == expiredUserId) {
      await _signOutExpiredRecovery(expiredUserId);
      if (_disposed) return;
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

  Future<void> dispose() async {
    _disposed = true;
    _generation++;
    _clearPending();
    await _authSubscription?.cancel();
    await _recoverySubscription?.cancel();
    await _markerWrite;
    await _controller.close();
  }

  Future<void> _readMarker() async {
    final epochAtStart = _recoveryEpoch;
    RecoveryMarker? marker;
    var known = true;
    try {
      marker = await _recoveryMarker.read();
    } on Object catch (error, stackTrace) {
      known = false;
      log(
        'recovery marker read failed',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (_recoveryEpoch != epochAtStart) return;
    _recoveringUserId = marker?.userId;
    _recoveringSince = marker?.startedAt;
    if (!known) return;
    _persistedMarker = marker;
    _persistedMarkerKnown = true;
    if (marker != null && marker.isExpiredAt(_clock.now())) {
      _expiredRecoveryUserId = marker.userId;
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

  void _clearRecovery() {
    _recoveringUserId = null;
    _recoveringSince = null;
    _syncMarker();
  }

  RecoveryMarker? get _desiredMarker {
    final userId = _recoveringUserId;
    final startedAt = _recoveringSince;
    if (userId == null || startedAt == null) return null;
    return RecoveryMarker(userId: userId, startedAt: startedAt);
  }

  void _clearPending() {
    _pendingUser = null;
    final settling = _settling;
    _settling = null;
    if (settling != null && !settling.isCompleted) settling.complete();
  }

  void _syncMarker() {
    if (_disposed || _markerWriteQueued) return;
    if (_persistedMarkerKnown &&
        _persistedMarker == _desiredMarker &&
        !_markerDirty) {
      return;
    }
    _markerWriteQueued = true;
    _markerWrite = _markerWrite.then((_) => _writeMarker());
  }

  Future<void> _writeMarker() async {
    _markerWriteQueued = false;
    if (_disposed) return;
    final value = _desiredMarker;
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

  void _set(UserSession session) {
    if (_disposed) return;
    if (_markerDirty) _syncMarker();
    if (session == _current) return;
    _current = session;
    _controller.add(session);
  }

  void _addError(Object error, StackTrace stackTrace) {
    if (_disposed) return;
    _controller.addError(error, stackTrace);
  }
}
