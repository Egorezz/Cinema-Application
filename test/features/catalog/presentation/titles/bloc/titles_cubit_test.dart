import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_titles_page.dart';
import 'package:cinema_app/features/catalog/presentation/titles/bloc/titles_cubit.dart';
import 'package:cinema_app/features/catalog/presentation/titles/bloc/titles_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetTitlesPage extends Mock implements GetTitlesPage;

void main() {
  const pageSize = 3;

  late _MockGetTitlesPage getTitlesPage;

  setUp(() {
    getTitlesPage = _MockGetTitlesPage();
  });

  List<HomeTitle> titles(List<int> ids) => [
    for (final id in ids)
      HomeTitle(id: id, type: TitleType.series, title: 'Сериал $id'),
  ];

  void stubPage(int offset, Future<List<HomeTitle>> Function() result) => when(
    () => getTitlesPage(
      offset: offset,
      limit: any(named: 'limit'),
      type: any(named: 'type'),
    ),
  ).thenAnswer((_) => result());

  TitlesCubit buildCubit() =>
      TitlesCubit(getTitlesPage: getTitlesPage, pageSize: pageSize);

  TitlesState loaded(List<int> ids, {int? nextOffset, bool hasMore = true}) =>
      TitlesState(
        status: TitlesStatus.success,
        items: titles(ids),
        nextOffset: nextOffset ?? ids.length,
        hasMore: hasMore,
      );

  Future<TitlesCubit> loadedCubit() async {
    stubPage(0, () async => titles([1, 2, 3]));
    final cubit = buildCubit();
    await cubit.load(type: TitleType.series);
    return cubit;
  }

  blocTest<TitlesCubit, TitlesState>(
    'TC4: load(series) emits loading then the first page',
    setUp: () => stubPage(0, () async => titles([1, 2, 3])),
    build: buildCubit,
    act: (cubit) => cubit.load(type: TitleType.series),
    expect: () => [
      const TitlesState(),
      loaded([1, 2, 3]),
    ],
    verify: (_) => verify(
      () => getTitlesPage(offset: 0, limit: pageSize, type: TitleType.series),
    ).called(1),
  );

  test('TC5: loadMore appends the next page without duplicates', () async {
    final cubit = await loadedCubit();
    addTearDown(cubit.close);
    stubPage(3, () async => titles([3, 4, 5]));

    await cubit.loadMore();

    verify(
      () => getTitlesPage(offset: 3, limit: pageSize, type: TitleType.series),
    ).called(1);
    expect(cubit.state, loaded([1, 2, 3, 4, 5], nextOffset: 6));
  });

  test('TC6: a short page ends the list and stops further requests', () async {
    final cubit = await loadedCubit();
    addTearDown(cubit.close);
    stubPage(3, () async => titles([4]));

    await cubit.loadMore();
    expect(cubit.state.hasMore, isFalse);

    await cubit.loadMore();

    verify(
      () => getTitlesPage(
        offset: 3,
        limit: any(named: 'limit'),
        type: any(named: 'type'),
      ),
    ).called(1);
    verifyNever(
      () => getTitlesPage(
        offset: 4,
        limit: any(named: 'limit'),
        type: any(named: 'type'),
      ),
    );
  });

  test('TC7: loadMore while a page is pending makes no second call', () async {
    final cubit = await loadedCubit();
    addTearDown(cubit.close);
    final pending = Completer<List<HomeTitle>>();
    stubPage(3, () => pending.future);

    final first = cubit.loadMore();
    final second = cubit.loadMore();
    expect(cubit.state.isLoadingMore, isTrue);

    pending.complete(titles([4, 5, 6]));
    await Future.wait([first, second]);

    verify(
      () => getTitlesPage(
        offset: 3,
        limit: any(named: 'limit'),
        type: any(named: 'type'),
      ),
    ).called(1);
    expect(cubit.state.isLoadingMore, isFalse);
  });

  test('TC8: first page failure, then retry loads it', () async {
    stubPage(0, () async => throw const CatalogNetworkFailure());
    final cubit = buildCubit();
    addTearDown(cubit.close);
    final states = <TitlesState>[];
    final subscription = cubit.stream.listen(states.add);
    addTearDown(subscription.cancel);

    await cubit.load();
    stubPage(0, () async => titles([1, 2, 3]));
    await cubit.retry();
    await pumpEventQueue();

    expect(states, [
      const TitlesState(),
      const TitlesState(
        status: TitlesStatus.failure,
        failure: CatalogNetworkFailure(),
      ),
      const TitlesState(),
      loaded([1, 2, 3]),
    ]);
  });

  test(
    'TC9: next page failure keeps items, blocks loadMore until retry',
    () async {
      final cubit = await loadedCubit();
      addTearDown(cubit.close);
      stubPage(3, () async => throw const CatalogUnknownFailure());

      await cubit.loadMore();
      expect(cubit.state.items, titles([1, 2, 3]));
      expect(cubit.state.loadMoreFailure, const CatalogUnknownFailure());

      await cubit.loadMore();
      verify(
        () => getTitlesPage(
          offset: 3,
          limit: any(named: 'limit'),
          type: any(named: 'type'),
        ),
      ).called(1);

      stubPage(3, () async => titles([4, 5, 6]));
      await cubit.retry();

      verify(
        () => getTitlesPage(
          offset: 3,
          limit: any(named: 'limit'),
          type: any(named: 'type'),
        ),
      ).called(1);
      expect(cubit.state, loaded([1, 2, 3, 4, 5, 6]));
    },
  );

  blocTest<TitlesCubit, TitlesState>(
    'TC10: an empty first page is success with no items and no more pages',
    setUp: () => stubPage(0, () async => const []),
    build: buildCubit,
    act: (cubit) => cubit.load(),
    expect: () => [
      const TitlesState(),
      const TitlesState(status: TitlesStatus.success, hasMore: false),
    ],
  );
}
