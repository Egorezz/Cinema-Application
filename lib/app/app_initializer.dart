import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/core/bloc/app_bloc_observer.dart';
import 'package:cinema_app/core/config/env_config.dart';
import 'package:cinema_app/core/supabase/supabase_initializer.dart';
import 'package:cinema_app/core/ui/widgets/app_error_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

class AppInitializer {
  const AppInitializer({this._supabase = const SupabaseInitializer()});

  final SupabaseInitializer _supabase;

  Future<GetIt> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();
    usePathUrlStrategy();
    if (!kDebugMode) ErrorWidget.builder = AppErrorWidget.builder;
    Bloc.observer = const AppBlocObserver();
    const config = EnvConfig.fromEnvironment();
    config.debugWarnIfIncomplete();
    final launchUri = Uri.base;
    final locator = GetIt.asNewInstance();
    final dependencies = AppDependencies(locator)..registerPlatform();
    await dependencies.claimRecoveryLaunch(launchUri: launchUri);
    await _supabase.initialize(config);
    dependencies
      ..registerBackend(Supabase.instance.client)
      ..registerFeatures(launchUri: launchUri);
    await dependencies.start();
    return locator;
  }
}
