import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/app/startup_error_app.dart';
import 'package:cinema_app/core/bloc/app_bloc_observer.dart';
import 'package:cinema_app/core/config/env_config.dart';
import 'package:cinema_app/core/supabase/supabase_init.dart';
import 'package:cinema_app/core/ui/widgets/app_error_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  if (!kDebugMode) ErrorWidget.builder = AppErrorWidget.builder;
  Bloc.observer = const AppBlocObserver();
  const config = EnvConfig.fromEnvironment();
  debugWarnMissingEnv(config);
  final launchUri = Uri.base;
  final AppDependencies dependencies;
  try {
    await initSupabase(config);
    dependencies = createDependencies(launchUri: launchUri);
  } on Object catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'startup',
      ),
    );
    runApp(StartupErrorApp(details: kDebugMode ? '$error' : null));
    return;
  }
  runApp(CinemaApp(dependencies: dependencies));
}
