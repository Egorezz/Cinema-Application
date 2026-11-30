import 'package:cinema_app/core/config/env_config.dart';
import 'package:cinema_app/core/supabase/supabase_init.dart';
import 'package:cinema_app/features/auth/data/repositories/supabase_auth_repository_impl.dart';
import 'package:cinema_app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/cubit/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const config = EnvConfig.fromEnvironment();

  Future<SupabaseAuthRepositoryImpl> reinit() async {
    await Supabase.instance.dispose();
    await initSupabase(config);
    return SupabaseAuthRepositoryImpl(Supabase.instance.client.auth);
  }

  testWidgets('TC10: session survives SDK re-init (page reload)', (_) async {
    await initSupabase(config);
    var repository = SupabaseAuthRepositoryImpl(Supabase.instance.client.auth);
    await repository.signOut();

    await repository.signIn(email: 'user@cinema.local', password: 'user12345');

    repository = await reinit();
    expect(repository.currentUser?.email, 'user@cinema.local');
    final cubit = AuthCubit(repository);
    expect(cubit.state.status, AuthStatus.authenticated);
    await cubit.close();

    await repository.signOut();
    repository = await reinit();
    expect(repository.currentUser, isNull);

    await Supabase.instance.dispose();
  });
}
