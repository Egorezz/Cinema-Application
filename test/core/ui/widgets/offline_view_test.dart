import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/widgets/offline_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('TC2: shows offline texts and retries on tap', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: OfflineView(onRetry: () => retries++)),
      ),
    );

    expect(find.text(AppStrings.offlineTitle), findsOneWidget);
    expect(find.text(AppStrings.offlineMessage), findsOneWidget);
    await tester.tap(find.text(AppStrings.retry));
    expect(retries, 1);
  });
}
