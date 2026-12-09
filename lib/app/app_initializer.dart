import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/core/bloc/app_bloc_observer.dart';
import 'package:cinema_app/core/config/env_config.dart';
import 'package:cinema_app/core/supabase/supabase_initializer.dart';
import 'package:cinema_app/core/ui/widgets/app_error_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

class AppInitializer {
  const AppInitializer({this._supabase = const SupabaseInitializer()});

  final SupabaseInitializer _supabase;

  Future<AppDependencies> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();
    usePathUrlStrategy();
    if (!kDebugMode) ErrorWidget.builder = AppErrorWidget.builder;
    Bloc.observer = const AppBlocObserver();
    const config = EnvConfig.fromEnvironment();
    config.debugWarnIfIncomplete();
    final launchUri = Uri.base;
    await _supabase.initialize(config);
    return createDependencies(launchUri: launchUri);
  }
}
