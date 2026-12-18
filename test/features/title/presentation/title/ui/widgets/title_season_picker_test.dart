import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_season_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget picker(List<int> seasons) => MaterialApp(
    home: Scaffold(
      body: TitleSeasonPicker(
        seasonNumbers: seasons,
        selected: seasons.first,
        onSelected: (_) {},
      ),
    ),
  );

  testWidgets('5.3-TC13: a new season count while tabs are shown rebuilds '
      'the tabs without errors', (tester) async {
    await tester.pumpWidget(picker(const [1, 2]));

    await tester.pumpWidget(picker(const [1, 2, 3]));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(Tab), findsNWidgets(3));
  });
}
