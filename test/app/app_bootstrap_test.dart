import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/app/app_bootstrap.dart';
import 'package:cinema_app/app/app_initializer.dart';
import 'package:cinema_app/app/startup_error_app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../helpers/fake_app_locator.dart';

class _ThrowingInitializer implements AppInitializer {
  @override
  Future<GetIt> initialize() async => throw StateError('boom');
}

class _FakeInitializer implements AppInitializer {
  @override
  Future<GetIt> initialize() async => const FakeAppLocator().create();
}

void main() {
  testWidgets('TC1: a failing initializer shows StartupErrorApp and reports '
      'the error as startup', (tester) async {
    final reported = <FlutterErrorDetails>[];
    final original = FlutterError.onError;
    FlutterError.onError = reported.add;
    final Widget root;
    try {
      root = await AppBootstrap(initializer: _ThrowingInitializer())
          .createRootApp();
    } finally {
      FlutterError.onError = original;
    }
    await tester.pumpWidget(root);

    expect(find.byType(StartupErrorApp), findsOneWidget);
    expect(find.textContaining('boom'), findsOneWidget);
    expect(reported, hasLength(1));
    expect(reported.single.exception, isA<StateError>());
    expect(reported.single.library, 'startup');
  });

  test(
    'TC2: a successful initializer yields CinemaApp without reports',
    () async {
      final reported = <FlutterErrorDetails>[];
      final original = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = original);

      final root = await AppBootstrap(initializer: _FakeInitializer())
          .createRootApp();

      expect(root, isA<CinemaApp>());
      expect(reported, isEmpty);
    },
  );
}
