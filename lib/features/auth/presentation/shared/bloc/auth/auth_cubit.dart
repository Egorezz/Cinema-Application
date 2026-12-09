import 'dart:async';

import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(_initialState(_repository.currentUser)) {
    _userSubscription = _repository.authStateChanges().listen(
      _onUser,
      onError: addError,
    );
    _recoverySubscription = _repository.passwordRecoveryRequests().listen(
      (_) => _onRecovery(),
      onError: addError,
    );
  }

  final AuthRepository _repository;
  late final StreamSubscription<AuthUser?> _userSubscription;
  late final StreamSubscription<void> _recoverySubscription;

  Future<void> signOut() => _repository.signOut();

  void finishPasswordRecovery() {
    final user = state.user;
    if (!state.recoveringPassword || user == null) return;
    emit(AuthState.authenticated(user));
  }

  void _onUser(AuthUser? user) {
    if (user == null) {
      emit(const AuthState.unauthenticated());
      return;
    }
    emit(
      AuthState.authenticated(
        user,
        recoveringPassword: state.recoveringPassword,
      ),
    );
  }

  void _onRecovery() {
    final user = state.user ?? _repository.currentUser;
    if (user == null) return;
    emit(AuthState.authenticated(user, recoveringPassword: true));
  }

  @override
  Future<void> close() async {
    await _userSubscription.cancel();
    await _recoverySubscription.cancel();
    await super.close();
  }

  static AuthState _initialState(AuthUser? user) => user == null
      ? const AuthState.unauthenticated()
      : AuthState.authenticated(user);
}
