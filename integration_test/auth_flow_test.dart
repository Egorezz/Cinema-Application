import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/app/router.dart';
import 'package:cinema_app/core/config/env_config.dart';
import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/supabase/supabase_init.dart';
import 'package:cinema_app/features/auth/data/repositories/supabase_auth_repository_impl.dart';
import 'package:cinema_app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/cubit/auth_state.dart';
import 'package:flutter/material.dart';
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

  Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsOneWidget);
  }

  testWidgets('TC24: session survives SDK re-init (page reload)', (_) async {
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

  testWidgets('TC18: seed user logs in and out through the UI', (tester) async {
    await initSupabase(config);
    final repository = SupabaseAuthRepositoryImpl(
      Supabase.instance.client.auth,
    );
    await repository.signOut();
    final router = createRouter(initialLocation: AppRoutes.login);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      CinemaApp(
        dependencies: AppDependencies(authRepository: repository),
        router: router,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email')),
      'user@cinema.local',
    );
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'user12345',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await pumpUntilFound(tester, find.text(AuthStrings.logoutButton));
    expect(find.byKey(const Key('home_page')), findsOneWidget);

    await tester.tap(find.text(AuthStrings.logoutButton));
    await pumpUntilFound(tester, find.text(AuthStrings.loginButton));
    expect(repository.currentUser, isNull);

    await Supabase.instance.dispose();
  });
}
