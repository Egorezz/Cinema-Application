import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/widgets/app_error_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _ThrowingWidget extends StatelessWidget {
  const _ThrowingWidget();

  @override
  Widget build(BuildContext context) => throw StateError('build failed');
}

void main() {
  testWidgets('TC5: a build error renders AppErrorWidget', (tester) async {
    final originalBuilder = ErrorWidget.builder;
    ErrorWidget.builder = AppErrorWidget.builder;
    try {
      await tester.pumpWidget(const _ThrowingWidget());

      expect(tester.takeException(), isA<StateError>());
      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(find.text(AppStrings.errorTitle), findsOneWidget);
    } finally {
      ErrorWidget.builder = originalBuilder;
    }
  });
}
