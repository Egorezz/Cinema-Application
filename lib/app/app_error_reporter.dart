import 'package:flutter/foundation.dart';

class AppErrorReporter {
  const AppErrorReporter();

  void report(Object error, StackTrace stackTrace, {required String library}) =>
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: library,
        ),
      );

  void onZoneError(Object error, StackTrace stackTrace) =>
      report(error, stackTrace, library: 'zone');
}
