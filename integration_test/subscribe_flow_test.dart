import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/core/config/env_config.dart';
import 'package:cinema_app/core/l10n/subscription_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/supabase/supabase_initializer.dart';
import 'package:cinema_app/features/subscriptions/data/repositories/supabase_subscription_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const config = EnvConfig.fromEnvironment();
  final button = find.byKey(const Key('subscribe_button'));

  Future<GetIt> createLocator() async {
    final locator = GetIt.asNewInstance();
    final dependencies = AppDependencies(locator)
      ..registerPlatform()
      ..registerBackend(Supabase.instance.client)
      ..registerFeatures(launchUri: Uri.base);
    await dependencies.start();
    return locator;
  }

  SupabaseSubscriptionRepositoryImpl createRepository() =>
      SupabaseSubscriptionRepositoryImpl(Supabase.instance.client);

  Future<void> openTitle(WidgetTester tester, int titleId) async {
    await tester.pumpWidget(
      CinemaApp(
        key: UniqueKey(),
        locator: await createLocator(),
        initialLocation: AppRoutes.titleLocation(titleId),
      ),
    );
  }

  Future<void> reload(WidgetTester tester, int titleId) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await Supabase.instance.dispose();
    await const SupabaseInitializer().initialize(config);
    await openTitle(tester, titleId);
  }

  Future<void> pumpUntilEnabled(WidgetTester tester, String label) async {
    bool isReady() =>
        find
            .descendant(of: button, matching: find.text(label))
            .evaluate()
            .isNotEmpty &&
        tester.widget<OutlinedButton>(button).enabled;
    for (var i = 0; i < 100 && !isReady(); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(isReady(), isTrue, reason: label);
  }

  testWidgets('7.8-TC20: subscribing and unsubscribing survive a page '
      'reload', (tester) async {
    await const SupabaseInitializer().initialize(config);
    final client = Supabase.instance.client;
    await client.auth.signInWithPassword(
      email: 'user@cinema.local',
      password: 'user12345',
    );
    final row = await client
        .from('titles')
        .select('id')
        .eq('title', 'Тестовый сериал 40')
        .eq('is_published', true)
        .single();
    final titleId = row['id'] as int;
    final wasSubscribed = await createRepository().isSubscribed(titleId);
    try {
      if (wasSubscribed) await createRepository().unsubscribe(titleId);

      await openTitle(tester, titleId);
      await pumpUntilEnabled(tester, SubscriptionStrings.subscribe);
      await tester.tap(button);
      await pumpUntilEnabled(tester, SubscriptionStrings.subscribed);

      await reload(tester, titleId);
      await pumpUntilEnabled(tester, SubscriptionStrings.subscribed);
      await tester.tap(button);
      await pumpUntilEnabled(tester, SubscriptionStrings.subscribe);

      await reload(tester, titleId);
      await pumpUntilEnabled(tester, SubscriptionStrings.subscribe);
    } finally {
      final repository = createRepository();
      await (wasSubscribed
          ? repository.subscribe(titleId)
          : repository.unsubscribe(titleId));
      await Supabase.instance.client.auth.signOut();
      await Supabase.instance.dispose();
    }
  });
}
