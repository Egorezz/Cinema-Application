import 'dart:async';

import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/usecases/finish_password_recovery.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_session.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_out.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_session.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required GetCurrentSession getCurrentSession,
    required WatchSession watchSession,
    required this._finishPasswordRecovery,
    required this._signOut,
  }) : super(_stateOf(getCurrentSession())) {
    _sessionSubscription = watchSession().listen(
      (session) => emit(_stateOf(session)),
      onError: addError,
    );
  }

  final FinishPasswordRecovery _finishPasswordRecovery;
  final SignOut _signOut;
  late final StreamSubscription<UserSession> _sessionSubscription;

  Future<void> signOut() async {
    if (state.signOutFailure != null) {
      emit(state.copyWith());
    }
    try {
      await _signOut();
    } on AuthFailure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(signOutFailure: failure));
    }
  }

  void finishPasswordRecovery() => _finishPasswordRecovery();

  @override
  Future<void> close() async {
    await _sessionSubscription.cancel();
    await super.close();
  }

  static AuthState _stateOf(UserSession session) {
    final user = session.user;
    if (user == null) return const AuthState.unauthenticated();
    return AuthState.authenticated(
      user,
      access: session.access,
      recoveringPassword: session.recoveringPassword,
    );
  }
}
