import 'package:cinema_app/features/auth/domain/entities/user_role.dart';
import 'package:equatable/equatable.dart';

class UserAccess extends Equatable {
  const UserAccess({required this.canOpenAdmin});

  const UserAccess.none() : canOpenAdmin = false;

  factory UserAccess.forRole(UserRole role) =>
      UserAccess(canOpenAdmin: role == UserRole.admin);

  final bool canOpenAdmin;

  @override
  List<Object?> get props => [canOpenAdmin];
}
