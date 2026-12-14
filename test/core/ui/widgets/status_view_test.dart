import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/widgets/empty_view.dart';
import 'package:cinema_app/core/ui/widgets/error_view.dart';
import 'package:cinema_app/core/ui/widgets/offline_view.dart';
import 'package:cinema_app/core/ui/widgets/status_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final views = <String, Widget>{
    AppStrings.emptyTitle: EmptyView(
      message: 'Нет результатов',
      actionLabel: 'Сбросить',
      onAction: () {},
    ),
    AppStrings.offlineTitle: OfflineView(onRetry: () {}),
    AppStrings.errorTitle: ErrorView(message: 'Ошибка', onRetry: () {}),
  };

  final hosts = <String, Widget Function(Widget)>{
    'scaffold body': (view) => Scaffold(body: view),
    'sliver fill remaining': (view) => Scaffold(
      body: CustomScrollView(
        slivers: [SliverFillRemaining(hasScrollBody: false, child: view)],
      ),
    ),
    'short box': (view) => Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(height: 200, child: view),
      ),
    ),
  };

  testWidgets('TC4: views lay out in every host without exceptions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final view in views.entries) {
      for (final host in hosts.entries) {
        await tester.pumpWidget(MaterialApp(home: host.value(view.value)));

        expect(
          tester.takeException(),
          isNull,
          reason: '${view.key} in ${host.key}',
        );
        expect(
          find.text(view.key),
          findsOneWidget,
          reason: '${view.key} in ${host.key}',
        );
      }
    }
  });

  test('TC13: action label and callback must be given together', () {
    expect(
      () => StatusView(
        icon: Icons.info,
        iconColor: Colors.black,
        title: 'Пусто',
        actionLabel: 'Сбросить',
      ),
      throwsAssertionError,
    );
    expect(() => EmptyView(onAction: () {}), throwsAssertionError);
  });
}
