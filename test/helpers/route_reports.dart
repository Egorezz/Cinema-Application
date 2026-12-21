import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

extension RouteReports on WidgetTester {
  List<Map<Object?, Object?>> recordRouteReports() {
    final reports = <Map<Object?, Object?>>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.navigation,
      (call) async {
        if (call.method == 'routeInformationUpdated') {
          reports.add(call.arguments as Map<Object?, Object?>);
        }
        return null;
      },
    );
    addTearDown(
      () => binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.navigation,
        null,
      ),
    );
    return reports;
  }
}
