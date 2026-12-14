import 'package:cinema_app/core/errors/failure.dart';
import 'package:cinema_app/core/errors/network_failure.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/widgets/error_view.dart';
import 'package:cinema_app/core/ui/widgets/failure_view.dart';
import 'package:cinema_app/core/ui/widgets/offline_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final class _NetworkFailure extends Failure implements NetworkFailure {
  const _NetworkFailure();
}

final class _OtherFailure extends Failure {
  const _OtherFailure();
}

void main() {
  testWidgets('TC3: picks OfflineView or ErrorView by failure', (tester) async {
    var retries = 0;
    Future<void> pumpView(Failure failure, {String? message}) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FailureView(
              failure: failure,
              message: message,
              onRetry: () => retries++,
            ),
          ),
        ),
      );
    }

    await pumpView(const _NetworkFailure());
    expect(find.byType(OfflineView), findsOneWidget);
    expect(find.byType(ErrorView), findsNothing);
    await tester.tap(find.text(AppStrings.retry));
    expect(retries, 1);

    await pumpView(const _OtherFailure(), message: 'boom');
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.byType(OfflineView), findsNothing);
    expect(find.text('boom'), findsOneWidget);
    await tester.tap(find.text(AppStrings.retry));
    expect(retries, 2);

    await pumpView(const _OtherFailure());
    expect(find.text(AppStrings.errorMessage), findsOneWidget);
  });
}
