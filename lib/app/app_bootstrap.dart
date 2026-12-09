import 'dart:async';

import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/app/app_error_reporter.dart';
import 'package:cinema_app/app/app_initializer.dart';
import 'package:cinema_app/app/startup_error_app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class AppBootstrap {
  const AppBootstrap({
    this._initializer = const AppInitializer(),
    this._errorReporter = const AppErrorReporter(),
  });

  final AppInitializer _initializer;
  final AppErrorReporter _errorReporter;

  Future<void> run() async => runZonedGuarded(
    () async => runApp(await createRootApp()),
    _errorReporter.onZoneError,
  );

  Future<Widget> createRootApp() async {
    try {
      final dependencies = await _initializer.initialize();
      return CinemaApp(dependencies: dependencies);
    } on Object catch (error, stackTrace) {
      _errorReporter.report(error, stackTrace, library: 'startup');
      return StartupErrorApp(details: kDebugMode ? '$error' : null);
    }
  }
}
