import 'package:cinema_app/features/auth/domain/repositories/admin_access_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseAdminAccessRepositoryImpl implements AdminAccessRepository {
  SupabaseAdminAccessRepositoryImpl(this._client);

  final sb.SupabaseClient _client;

  @override
  Future<bool> isAdmin() async => await _client.rpc<bool>('is_admin');
}
