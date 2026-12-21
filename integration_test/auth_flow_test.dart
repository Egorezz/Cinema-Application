import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/core/config/env_config.dart';
import 'package:cinema_app/core/supabase/supabase_initializer.dart';
import 'package:cinema_app/features/auth/data/repositories/supabase_auth_repository_impl.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/usecases/update_password.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'package:web/web.dart' as web;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const config = EnvConfig.fromEnvironment();
  const resetUrl = 'http://localhost:3000/reset-password';

  SupabaseAuthRepositoryImpl createRepository() => SupabaseAuthRepositoryImpl(
    Supabase.instance.client.auth,
    passwordResetRedirectUrl: resetUrl,
  );

  Future<GetIt> createLocator() async {
    final locator = GetIt.asNewInstance();
    final dependencies = AppDependencies(locator)
      ..registerPlatform()
      ..registerBackend(Supabase.instance.client)
      ..registerFeatures(launchUri: Uri.base);
    await dependencies.start();
    return locator;
  }

  Future<SupabaseAuthRepositoryImpl> reinit() async {
    await Supabase.instance.dispose();
    await const SupabaseInitializer().initialize(config);
    return createRepository();
  }

  Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsOneWidget);
  }

  testWidgets('TC24: session survives SDK re-init (page reload)', (_) async {
    await const SupabaseInitializer().initialize(config);
    var repository = createRepository();
    await repository.signOut();

    await repository.signIn(email: 'user@cinema.local', password: 'user12345');

    repository = await reinit();
    expect(repository.currentUser?.email, 'user@cinema.local');
    final locator = await createLocator();
    final cubit = locator<AuthCubit>();
    expect(cubit.state.status, AuthStatus.authenticated);
    await cubit.close();
    await locator.reset();

    await repository.signOut();
    repository = await reinit();
    expect(repository.currentUser, isNull);

    await Supabase.instance.dispose();
  });

  testWidgets('TC11: guest opens /watch/1, logs in, returns, logs out', (
    tester,
  ) async {
    await const SupabaseInitializer().initialize(config);
    final repository = createRepository();
    await repository.signOut();
    await tester.pumpWidget(
      CinemaApp(locator: await createLocator(), initialLocation: '/watch/1'),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login_page')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login_email')),
      'user@cinema.local',
    );
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'user12345',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    final episodePage = find.byKey(const Key('player_page'));
    await pumpUntilFound(tester, episodePage);
    expect(
      GoRouter.of(tester.element(episodePage)).state.uri.toString(),
      '/watch/1',
    );

    await repository.signOut();
    await pumpUntilFound(tester, find.byKey(const Key('login_page')));
    expect(repository.currentUser, isNull);

    await Supabase.instance.dispose();
  });

  testWidgets('TC186: browser Back after sign-in leaves the guarded page', (
    tester,
  ) async {
    await const SupabaseInitializer().initialize(config);
    final repository = createRepository();
    await repository.signOut();
    try {
      await tester.pumpWidget(
        CinemaApp(locator: await createLocator(), initialLocation: '/about'),
      );
      await tester.pumpAndSettle();
      final aboutPage = find.byKey(const Key('about_page'));
      expect(aboutPage, findsOneWidget);

      GoRouter.of(tester.element(aboutPage)).go('/watch/1');
      await pumpUntilFound(tester, find.byKey(const Key('login_page')));
      await tester.enterText(
        find.byKey(const Key('login_email')),
        'user@cinema.local',
      );
      await tester.enterText(
        find.byKey(const Key('login_password')),
        'user12345',
      );
      await tester.tap(find.byKey(const Key('login_submit')));
      await pumpUntilFound(tester, find.byKey(const Key('player_page')));

      web.window.history.back();
      await pumpUntilFound(tester, aboutPage);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(aboutPage, findsOneWidget);
      expect(find.byKey(const Key('login_page')), findsNothing);
      expect(find.byKey(const Key('player_page')), findsNothing);
    } finally {
      await repository.signOut();
      await Supabase.instance.dispose();
    }
  });

  testWidgets('TC53: changed password replaces the old one and signs out', (
    _,
  ) async {
    const email = 'user@cinema.local';
    const oldPassword = 'user12345';
    const newPassword = 'user54321';
    await const SupabaseInitializer().initialize(config);
    final repository = createRepository();
    final updatePassword = UpdatePassword(repository: repository);
    await repository.signOut();
    try {
      await repository.signIn(email: email, password: oldPassword);
      await updatePassword(password: newPassword);
      expect(repository.currentUser, isNull);

      await expectLater(
        repository.signIn(email: email, password: oldPassword),
        throwsA(isA<InvalidCredentialsFailure>()),
      );
      final user = await repository.signIn(email: email, password: newPassword);
      expect(user.email, email);
    } finally {
      await repository.signOut();
      try {
        await repository.signIn(email: email, password: newPassword);
        await updatePassword(password: oldPassword);
      } on AuthFailure {
        await repository.signIn(email: email, password: oldPassword);
        await repository.signOut();
      }
      await Supabase.instance.dispose();
    }
  });
}
