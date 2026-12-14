import 'package:cinema_app/core/ui/widgets/app_logo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('TC36: logo in a narrow slot does not overflow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: SizedBox(width: 60, child: AppLogo())),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
