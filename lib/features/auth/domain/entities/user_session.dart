import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/user_access.dart';
import 'package:equatable/equatable.dart';

class UserSession extends Equatable {
  const UserSession.signedIn(
    AuthUser this.user, {
    required this.access,
    this.recoveringPassword = false,
  });

  const UserSession.guest()
    : user = null,
      access = const UserAccess.none(),
      recoveringPassword = false;

  final AuthUser? user;
  final UserAccess access;
  final bool recoveringPassword;

  bool get isSignedIn => user != null;

  @override
  List<Object?> get props => [user, access, recoveringPassword];
}
