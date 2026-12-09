import 'dart:async';

import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/resolve_user_access.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_password_recovery.dart';

class SessionRepositoryImpl implements SessionRepository {
  SessionRepositoryImpl({
    required this._authRepository,
    required this._resolveUserAccess,
    required this._watchPasswordRecovery,
  });

  final AuthRepository _authRepository;
  final ResolveUserAccess _resolveUserAccess;
  final WatchPasswordRecovery _watchPasswordRecovery;
  final _controller = StreamController<UserSession>.broadcast();
  StreamSubscription<AuthUser?>? _authSubscription;
  StreamSubscription<AuthUser>? _recoverySubscription;
  UserSession _current = const UserSession.guest();
  int _generation = 0;
  AuthUser? _pendingUser;
  String? _recoveringUserId;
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
    final user = _authRepository.currentUser;
    if (user != null) {
      final access = await _resolveUserAccess();
      if (_disposed) return;
      _current = UserSession.signedIn(
        user,
        access: access,
        recoveringPassword: user.id == _recoveringUserId,
      );
    }
    _authSubscription = _authRepository.authStateChanges().listen(
      (user) => unawaited(_onUserGuarded(user)),
      onError: _addError,
    );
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
    await _authSubscription?.cancel();
    await _recoverySubscription?.cancel();
    await _controller.close();
  }

  Future<void> _onUserGuarded(AuthUser? user) async {
    try {
      await _onUser(user);
    } on Object catch (error, stackTrace) {
      _addError(error, stackTrace);
    }
  }

  Future<void> _onUser(AuthUser? user) async {
    if (user == null) {
      _generation++;
      _pendingUser = null;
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
      _pendingUser = null;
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
    if (_current.isSignedIn) _set(const UserSession.guest());
    final access = await _resolveUserAccess();
    if (generation != _generation) return;
    final latest = _pendingUser;
    _pendingUser = null;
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
    _recoveringUserId = user.id;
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

  void _clearRecovery() => _recoveringUserId = null;

  void _set(UserSession session) {
    if (_disposed || session == _current) return;
    _current = session;
    _controller.add(session);
  }

  void _addError(Object error, StackTrace stackTrace) {
    if (_disposed) return;
    _controller.addError(error, stackTrace);
  }
}
