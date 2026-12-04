import 'package:cinema_app/features/auth/data/repositories/supabase_admin_access_repository_impl.dart';
import 'package:cinema_app/features/auth/data/repositories/supabase_auth_repository_impl.dart';
import 'package:cinema_app/features/auth/domain/repositories/admin_access_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

class AppDependencies {
  const AppDependencies({
    required this.authRepository,
    required this.adminAccessRepository,
  });

  final AuthRepository authRepository;
  final AdminAccessRepository adminAccessRepository;
}

AppDependencies createDependencies() {
  final client = Supabase.instance.client;
  return AppDependencies(
    authRepository: SupabaseAuthRepositoryImpl(client.auth),
    adminAccessRepository: SupabaseAdminAccessRepositoryImpl(client),
  );
}
