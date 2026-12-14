import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/widgets/empty_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpView(WidgetTester tester, EmptyView view) {
    return tester.pumpWidget(MaterialApp(home: Scaffold(body: view)));
  }

  testWidgets('TC1: shows title, optional message and action', (tester) async {
    await pumpView(tester, const EmptyView());
    expect(find.text(AppStrings.emptyTitle), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);

    var actions = 0;
    await pumpView(
      tester,
      EmptyView(
        message: 'Измените фильтры',
        actionLabel: 'Сбросить',
        onAction: () => actions++,
      ),
    );
    expect(find.text('Измените фильтры'), findsOneWidget);
    await tester.tap(find.text('Сбросить'));
    expect(actions, 1);
  });
}
