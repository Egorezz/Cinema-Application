import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:equatable/equatable.dart';

enum AuthStatus { authenticated, unauthenticated }

class AuthState extends Equatable {
  const AuthState._(this.status, this.user);

  const AuthState.authenticated(AuthUser user)
    : this._(AuthStatus.authenticated, user);

  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated, null);

  final AuthStatus status;
  final AuthUser? user;

  @override
  List<Object?> get props => [status, user];
}
