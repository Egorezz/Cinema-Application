import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/user_access.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/recovery_exit.dart';
import 'package:equatable/equatable.dart';

enum AuthStatus { authenticated, unauthenticated }

class AuthState extends Equatable {
  const AuthState._(
    this.status,
    this.user, {
    this.access = const UserAccess.none(),
    this.recoveringPassword = false,
    this.signOutFailure,
    this.recoveryExit = RecoveryExit.none,
  });

  const AuthState.authenticated(
    AuthUser user, {
    UserAccess access = const UserAccess.none(),
    bool recoveringPassword = false,
    AuthFailure? signOutFailure,
    RecoveryExit recoveryExit = RecoveryExit.none,
  }) : this._(
         AuthStatus.authenticated,
         user,
         access: access,
         recoveringPassword: recoveringPassword,
         signOutFailure: signOutFailure,
         recoveryExit: recoveryExit,
       );

  const AuthState.unauthenticated({
    RecoveryExit recoveryExit = RecoveryExit.none,
  }) : this._(AuthStatus.unauthenticated, null, recoveryExit: recoveryExit);

  final AuthStatus status;
  final AuthUser? user;
  final UserAccess access;
  final bool recoveringPassword;
  final AuthFailure? signOutFailure;
  final RecoveryExit recoveryExit;

  AuthState copyWith({
    AuthFailure? signOutFailure,
    RecoveryExit? recoveryExit,
  }) => AuthState._(
    status,
    user,
    access: access,
    recoveringPassword: recoveringPassword,
    signOutFailure: signOutFailure,
    recoveryExit: recoveryExit ?? this.recoveryExit,
  );

  @override
  List<Object?> get props => [
    status,
    user,
    access,
    recoveringPassword,
    signOutFailure,
    recoveryExit,
  ];
}
