import 'package:cinema_app/features/auth/domain/entities/user_role.dart';
import 'package:cinema_app/features/auth/domain/repositories/user_role_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseUserRoleRepositoryImpl implements UserRoleRepository {
  SupabaseUserRoleRepositoryImpl(this._client);

  final sb.SupabaseClient _client;

  @override
  Future<UserRole> currentRole() async =>
      await _client.rpc<bool>('is_admin') ? UserRole.admin : UserRole.user;
}
