import 'package:cinema_app/app/startup_error_app.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('TC6: shows the startup error without retry', (tester) async {
    await tester.pumpWidget(const StartupErrorApp());

    expect(find.text(AppStrings.startupErrorTitle), findsOneWidget);
    expect(find.text(AppStrings.startupErrorMessage), findsOneWidget);
    expect(find.text(AppStrings.retry), findsNothing);
  });

  testWidgets('TC12: shows the error details instead of the generic text', (
    tester,
  ) async {
    await tester.pumpWidget(
      const StartupErrorApp(details: 'Supabase is not configured'),
    );

    expect(find.text('Supabase is not configured'), findsOneWidget);
    expect(find.text(AppStrings.startupErrorMessage), findsNothing);
  });
}
