import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/user_access.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:equatable/equatable.dart';

enum AuthStatus { authenticated, unauthenticated }

class AuthState extends Equatable {
  const AuthState._(
    this.status,
    this.user, {
    this.access = const UserAccess.none(),
    this.recoveringPassword = false,
    this.signOutFailure,
  });

  const AuthState.authenticated(
    AuthUser user, {
    UserAccess access = const UserAccess.none(),
    bool recoveringPassword = false,
    AuthFailure? signOutFailure,
  }) : this._(
         AuthStatus.authenticated,
         user,
         access: access,
         recoveringPassword: recoveringPassword,
         signOutFailure: signOutFailure,
       );

  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated, null);

  final AuthStatus status;
  final AuthUser? user;
  final UserAccess access;
  final bool recoveringPassword;
  final AuthFailure? signOutFailure;

  AuthState copyWith({AuthFailure? signOutFailure}) => AuthState._(
    status,
    user,
    access: access,
    recoveringPassword: recoveringPassword,
    signOutFailure: signOutFailure,
  );

  @override
  List<Object?> get props => [
    status,
    user,
    access,
    recoveringPassword,
    signOutFailure,
  ];
}
