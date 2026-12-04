import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/core/bloc/app_bloc_observer.dart';
import 'package:cinema_app/core/config/env_config.dart';
import 'package:cinema_app/core/supabase/supabase_init.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  Bloc.observer = const AppBlocObserver();
  const config = EnvConfig.fromEnvironment();
  debugWarnMissingEnv(config);
  final launchUri = Uri.base;
  await initSupabase(config);
  runApp(CinemaApp(dependencies: createDependencies(launchUri: launchUri)));
}
