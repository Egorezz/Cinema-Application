import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:equatable/equatable.dart';

enum AuthStatus { authenticated, unauthenticated }

class AuthState extends Equatable {
  const AuthState._(this.status, this.user, {this.recoveringPassword = false});

  const AuthState.authenticated(
    AuthUser user, {
    bool recoveringPassword = false,
  }) : this._(
         AuthStatus.authenticated,
         user,
         recoveringPassword: recoveringPassword,
       );

  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated, null);

  final AuthStatus status;
  final AuthUser? user;
  final bool recoveringPassword;

  @override
  List<Object?> get props => [status, user, recoveringPassword];
}
