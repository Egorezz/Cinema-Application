import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/presentation/titles/bloc/titles_cubit.dart';
import 'package:cinema_app/features/catalog/presentation/titles/bloc/titles_state.dart';
import 'package:cinema_app/features/catalog/presentation/titles/ui/titles_page.dart';
import 'package:cinema_app/main.dart' as app;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpUntil(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 100 && !done(); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(done(), isTrue);
  }

  testWidgets('TC27: /titles?type=series loads page 2 on scroll without '
      'duplicates', (tester) async {
    await app.main();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_page')), findsOneWidget);

    GoRouter.of(tester.element(find.byKey(const Key('home_page'))))
        .go('/titles?type=series');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('titles_page')), findsOneWidget);

    TitlesState state() =>
        tester.element(find.byType(TitlesPage)).read<TitlesCubit>().state;

    await pumpUntil(tester, () => state().status == TitlesStatus.success);
    expect(state().items, hasLength(24));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith('titles_item_'),
      ),
      findsWidgets,
    );

    final scroll = find.byKey(const Key('titles_scroll'));
    for (var i = 0; i < 30 && (state().hasMore || state().isLoadingMore); i++) {
      await tester.drag(scroll, const Offset(0, -3000));
      await tester.pumpAndSettle();
    }
    await pumpUntil(tester, () => !state().hasMore && !state().isLoadingMore);

    final items = state().items;
    expect(items.length, greaterThan(24));
    expect(items.map((title) => title.id).toSet(), hasLength(items.length));
    expect(items.every((title) => title.type == TitleType.series), isTrue);
    expect(state().loadMoreFailure, isNull);
    expect(find.byKey(const Key('titles_load_more_error')), findsNothing);
  });
}
