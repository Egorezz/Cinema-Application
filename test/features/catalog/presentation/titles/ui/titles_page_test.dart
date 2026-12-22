import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/l10n/catalog_strings.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/presentation/titles/bloc/titles_cubit.dart';
import 'package:cinema_app/features/catalog/presentation/titles/bloc/titles_state.dart';
import 'package:cinema_app/features/catalog/presentation/titles/ui/titles_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockTitlesCubit extends MockCubit<TitlesState> implements TitlesCubit;

void main() {
  late _MockTitlesCubit cubit;

  setUp(() {
    cubit = _MockTitlesCubit();
    when(() => cubit.loadMore()).thenAnswer((_) async {});
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  List<HomeTitle> titles(int count) => [
    for (var id = 1; id <= count; id++)
      HomeTitle(id: id, type: TitleType.movie, title: 'Фильм $id', year: 2020),
  ];

  TitlesState success(
    int count, {
    bool hasMore = true,
    bool isLoadingMore = false,
    CatalogFailure? loadMoreFailure,
  }) => TitlesState(
    status: TitlesStatus.success,
    items: titles(count),
    nextOffset: count,
    hasMore: hasMore,
    isLoadingMore: isLoadingMore,
    loadMoreFailure: loadMoreFailure,
  );

  Future<GoRouter> pumpPage(
    WidgetTester tester,
    TitlesState state, {
    TitleType? type,
    Size size = const Size(800, 3000),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => cubit.state).thenReturn(state);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, _) => BlocProvider<TitlesCubit>.value(
            value: cubit,
            child: TitlesPage(type: type),
          ),
        ),
        GoRoute(
          path: AppRoutes.title,
          builder: (context, _) => const Text('title page'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    return router;
  }

  testWidgets('TC11: loading shows the skeleton grid', (tester) async {
    await pumpPage(tester, const TitlesState());

    expect(find.byKey(const Key('titles_skeleton')), findsOneWidget);
  });

  testWidgets('TC12: network failure shows OfflineView and retries', (
    tester,
  ) async {
    await pumpPage(
      tester,
      const TitlesState(
        status: TitlesStatus.failure,
        failure: CatalogNetworkFailure(),
      ),
    );

    expect(find.byType(OfflineView), findsOneWidget);
    await tester.tap(find.text(AppStrings.retry));
    verify(() => cubit.retry()).called(1);
  });

  testWidgets('TC13: empty success shows «Ничего не найдено»', (tester) async {
    await pumpPage(
      tester,
      const TitlesState(status: TitlesStatus.success, hasMore: false),
    );

    expect(find.text(AppStrings.emptyTitle), findsOneWidget);
  });

  testWidgets('TC14: heading follows the type', (tester) async {
    for (final (type, heading) in const [
      (TitleType.series, CatalogStrings.series),
      (TitleType.movie, CatalogStrings.movies),
      (null, CatalogStrings.allTitles),
    ]) {
      await pumpPage(tester, success(2, hasMore: false), type: type);

      expect(
        find.descendant(
          of: find.byType(ContentContainer),
          matching: find.text(heading),
        ),
        findsOneWidget,
        reason: '$type',
      );
    }
  });

  testWidgets('TC15: scrolling to the bottom calls loadMore', (tester) async {
    await pumpPage(tester, success(30), size: const Size(800, 600));
    verifyNever(() => cubit.loadMore());

    await tester.fling(
      find.byKey(const Key('titles_scroll')),
      const Offset(0, -20000),
      5000,
    );
    await tester.pumpAndSettle();

    verify(() => cubit.loadMore()).called(greaterThanOrEqualTo(1));
  });

  testWidgets('TC16: content shorter than the viewport loads more without a '
      'gesture', (tester) async {
    await pumpPage(tester, success(2), size: const Size(800, 600));

    verify(() => cubit.loadMore()).called(greaterThanOrEqualTo(1));
  });

  testWidgets('TC17: next page failure shows an inline retry under the grid', (
    tester,
  ) async {
    await pumpPage(
      tester,
      success(2, loadMoreFailure: const CatalogUnknownFailure()),
    );

    final error = find.byKey(const Key('titles_load_more_error'));
    expect(error, findsOneWidget);
    expect(find.byKey(const Key('titles_item_1')), findsOneWidget);
    expect(
      tester.getTopLeft(error).dy,
      greaterThanOrEqualTo(
        tester.getBottomLeft(find.byKey(const Key('titles_item_1'))).dy,
      ),
    );

    await tester.tap(
      find.descendant(of: error, matching: find.text(AppStrings.retry)),
    );
    verify(() => cubit.retry()).called(1);
  });

  testWidgets('TC18: footer shows progress while loading more and nothing at '
      'the end', (tester) async {
    await pumpPage(tester, success(2, isLoadingMore: true));
    expect(find.byKey(const Key('titles_load_more')), findsOneWidget);

    await pumpPage(tester, success(2, hasMore: false));
    expect(find.byKey(const Key('titles_load_more')), findsNothing);
    expect(find.byKey(const Key('titles_load_more_error')), findsNothing);
  });

  testWidgets('TC19: tapping a card opens /title/<id>', (tester) async {
    when(() => cubit.state).thenReturn(
      const TitlesState(
        status: TitlesStatus.success,
        items: [HomeTitle(id: 7, type: TitleType.movie, title: 'Семь')],
        nextOffset: 1,
        hasMore: false,
      ),
    );
    final router = await pumpPage(tester, cubit.state);

    await tester.tap(find.byKey(const Key('titles_item_7')));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/title/7');
  });
}
