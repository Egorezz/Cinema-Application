import 'dart:async';

import 'package:cinema_app/app/app_error_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'TC3: an uncaught async error in the guarded zone is reported as zone',
    () async {
      final reported = <FlutterErrorDetails>[];
      final original = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = original);
      final error = StateError('async');
      final done = Completer<void>();

      runZonedGuarded(
        () => unawaited(Future<void>.microtask(() => throw error)),
        (error, stackTrace) {
          const AppErrorReporter().onZoneError(error, stackTrace);
          done.complete();
        },
      );
      await done.future;

      expect(reported, hasLength(1));
      expect(reported.single.exception, same(error));
      expect(reported.single.library, 'zone');
    },
  );
}
