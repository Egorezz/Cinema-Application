import 'package:cinema_app/features/auth/domain/entities/user_role.dart';

abstract interface class UserRoleRepository {
  Future<UserRole> currentRole();
}
