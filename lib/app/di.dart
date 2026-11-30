import 'package:cinema_app/features/auth/data/repositories/supabase_auth_repository_impl.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

class AppDependencies {
  const AppDependencies({required this.authRepository});

  final AuthRepository authRepository;
}

AppDependencies createDependencies() => AppDependencies(
  authRepository: SupabaseAuthRepositoryImpl(Supabase.instance.client.auth),
);
