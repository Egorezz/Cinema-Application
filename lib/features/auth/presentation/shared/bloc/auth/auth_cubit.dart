import 'dart:async';

import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/usecases/acknowledge_recovery_moved_away.dart';
import 'package:cinema_app/features/auth/domain/usecases/cancel_password_recovery.dart';
import 'package:cinema_app/features/auth/domain/usecases/finish_password_recovery.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_session.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_recovery_moved_away_pending.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_out.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_recovery_moved_away.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_session.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/recovery_exit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required GetCurrentSession getCurrentSession,
    required WatchSession watchSession,
    required WatchRecoveryMovedAway watchRecoveryMovedAway,
    required this._finishPasswordRecovery,
    required this._cancelPasswordRecovery,
    required GetRecoveryMovedAwayPending getRecoveryMovedAwayPending,
    required this._acknowledgeRecoveryMovedAway,
    required this._signOut,
  }) : super(
         _stateOf(getCurrentSession()).copyWith(
           recoveryExit: getRecoveryMovedAwayPending()
               ? RecoveryExit.movedAway
               : null,
         ),
       ) {
    _sessionSubscription = watchSession().listen(_onSession, onError: addError);
    _movedAwaySubscription = watchRecoveryMovedAway().listen(
      (_) => _onMovedAway(),
      onError: addError,
    );
  }

  final FinishPasswordRecovery _finishPasswordRecovery;
  final CancelPasswordRecovery _cancelPasswordRecovery;
  final SignOut _signOut;
  final AcknowledgeRecoveryMovedAway _acknowledgeRecoveryMovedAway;
  late final StreamSubscription<UserSession> _sessionSubscription;
  late final StreamSubscription<void> _movedAwaySubscription;
  bool _cancelRequested = false;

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

  Future<void> cancelPasswordRecovery() async {
    if (state.signOutFailure != null) {
      emit(state.copyWith());
    }
    _cancelRequested = true;
    try {
      await _cancelPasswordRecovery();
    } on AuthFailure catch (failure) {
      _cancelRequested = false;
      if (isClosed) return;
      emit(state.copyWith(signOutFailure: failure));
    }
  }

  void acknowledgeRecoveryExit() {
    _acknowledgeRecoveryMovedAway();
    if (state.recoveryExit == RecoveryExit.none) return;
    emit(
      state.copyWith(
        signOutFailure: state.signOutFailure,
        recoveryExit: RecoveryExit.none,
      ),
    );
  }

  void _onSession(UserSession session) {
    var exit = state.recoveryExit;
    if (_cancelRequested && !session.recoveringPassword) {
      _cancelRequested = false;
      exit = RecoveryExit.cancelled;
    }
    emit(_stateOf(session).copyWith(recoveryExit: exit));
  }

  void _onMovedAway() {
    _cancelRequested = false;
    emit(
      state.copyWith(
        signOutFailure: state.signOutFailure,
        recoveryExit: RecoveryExit.movedAway,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _sessionSubscription.cancel();
    await _movedAwaySubscription.cancel();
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
