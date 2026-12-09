import 'dart:async';

import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_user.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_out.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_auth_user.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_password_recovery.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required this._getCurrentUser,
    required WatchAuthUser watchAuthUser,
    required WatchPasswordRecovery watchPasswordRecovery,
    required this._signOut,
  }) : super(_initialState(_getCurrentUser())) {
    _userSubscription = watchAuthUser().listen(_onUser, onError: addError);
    _recoverySubscription = watchPasswordRecovery().listen(
      (_) => _onRecovery(),
      onError: addError,
    );
  }

  final GetCurrentUser _getCurrentUser;
  final SignOut _signOut;
  late final StreamSubscription<AuthUser?> _userSubscription;
  late final StreamSubscription<void> _recoverySubscription;

  Future<void> signOut() => _signOut();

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
    final user = state.user ?? _getCurrentUser();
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
