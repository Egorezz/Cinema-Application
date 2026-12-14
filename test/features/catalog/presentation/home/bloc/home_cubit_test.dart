import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/catalog/domain/entities/catalog_genre.dart';
import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/new_episode.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_catalog_genres.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_continue_watching.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_new_episodes.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_popular_titles.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_cubit.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_section.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetContinueWatching extends Mock implements GetContinueWatching;

class _MockGetNewEpisodes extends Mock implements GetNewEpisodes;

class _MockGetPopularTitles extends Mock implements GetPopularTitles;

class _MockGetCatalogGenres extends Mock implements GetCatalogGenres;

void main() {
  const genreA = CatalogGenre(id: 1, name: 'A');
  const genreB = CatalogGenre(id: 2, name: 'B');
  const genreC = CatalogGenre(id: 3, name: 'C');
  const continueItem = ContinueWatchingItem(
    titleId: 3,
    type: TitleType.movie,
    title: 'Фильм',
    positionSec: 40,
  );
  const newEpisode = NewEpisode(
    episodeId: 7,
    titleId: 2,
    title: 'Сериал',
    seasonNumber: 1,
    episodeNumber: 2,
  );
  const popular = HomeTitle(id: 9, type: TitleType.movie, title: 'Хит');
  const genreTitle = HomeTitle(id: 10, type: TitleType.series, title: 'Жанр');

  late _MockGetContinueWatching getContinueWatching;
  late _MockGetNewEpisodes getNewEpisodes;
  late _MockGetPopularTitles getPopularTitles;
  late _MockGetCatalogGenres getCatalogGenres;

  setUp(() {
    getContinueWatching = _MockGetContinueWatching();
    getNewEpisodes = _MockGetNewEpisodes();
    getPopularTitles = _MockGetPopularTitles();
    getCatalogGenres = _MockGetCatalogGenres();
  });

  HomeCubit buildCubit() => HomeCubit(
    getContinueWatching: getContinueWatching,
    getNewEpisodes: getNewEpisodes,
    getPopularTitles: getPopularTitles,
    getCatalogGenres: getCatalogGenres,
  );

  void stubTop({
    Future<List<ContinueWatchingItem>> Function()? continueWatching,
    Future<List<NewEpisode>> Function()? newEpisodes,
    Future<List<HomeTitle>> Function()? popularTitles,
    Future<List<CatalogGenre>> Function()? genres,
  }) {
    when(() => getContinueWatching())
        .thenAnswer((_) => (continueWatching ?? () async => [continueItem])());
    when(() => getNewEpisodes())
        .thenAnswer((_) => (newEpisodes ?? () async => [newEpisode])());
    when(() => getPopularTitles())
        .thenAnswer((_) => (popularTitles ?? () async => [popular])());
    when(() => getCatalogGenres())
        .thenAnswer((_) => (genres ?? () async => [genreA, genreB, genreC])());
  }

  void stubGenreRow(int id, Future<List<HomeTitle>> Function() answer) =>
      when(() => getPopularTitles(genreId: id)).thenAnswer((_) => answer());

  void verifyNoGenreRowRequest() => verifyNever(
    () => getPopularTitles(
      genreId: any(named: 'genreId', that: isNotNull),
    ),
  );

  test('TC4: genre rows start idle and load lazily, once, and retry only '
      'failed rows', () async {
    stubTop();
    stubGenreRow(1, () async => [genreTitle]);
    stubGenreRow(2, () async => throw const CatalogUnknownFailure());
    final cubit = buildCubit();
    addTearDown(cubit.close);

    await cubit.load();

    expect(
      cubit.state.genres,
      const HomeSectionLoaded<CatalogGenre>([genreA, genreB, genreC]),
    );
    expect(cubit.state.genreRows, const {
      1: HomeSectionIdle<HomeTitle>(),
      2: HomeSectionIdle<HomeTitle>(),
      3: HomeSectionIdle<HomeTitle>(),
    });
    verifyNoGenreRowRequest();

    await cubit.loadGenreRow(1);
    await cubit.loadGenreRow(1);
    await cubit.loadGenreRow(2);

    expect(cubit.state.genreRows, const {
      1: HomeSectionLoaded<HomeTitle>([genreTitle]),
      2: HomeSectionFailed<HomeTitle>(CatalogUnknownFailure()),
      3: HomeSectionIdle<HomeTitle>(),
    });
    verify(() => getPopularTitles(genreId: 1)).called(1);

    stubGenreRow(2, () async => [genreTitle]);
    await cubit.retry();

    expect(cubit.state.genreRows, const {
      1: HomeSectionLoaded<HomeTitle>([genreTitle]),
      2: HomeSectionLoaded<HomeTitle>([genreTitle]),
      3: HomeSectionIdle<HomeTitle>(),
    });
    verify(() => getPopularTitles(genreId: 2)).called(2);
    verifyNever(() => getPopularTitles(genreId: 1));
    verifyNever(() => getPopularTitles(genreId: 3));
    verify(() => getCatalogGenres()).called(1);
  });

  test('TC4: failed top rows with idle genre rows show the failure page '
      'without genre requests', () async {
    Future<List<T>> offline<T>() async => throw const CatalogNetworkFailure();
    stubTop(
      continueWatching: offline,
      newEpisodes: offline,
      popularTitles: offline,
      genres: () async => [genreA, genreB],
    );
    final cubit = buildCubit();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.genreRows, const {
      1: HomeSectionIdle<HomeTitle>(),
      2: HomeSectionIdle<HomeTitle>(),
    });
    expect(cubit.state.showFailurePage, isTrue);
    expect(cubit.state.firstFailure, const CatalogNetworkFailure());
    verifyNoGenreRowRequest();
  });

  blocTest<HomeCubit, HomeState>(
    'TC5: load emits all loading first, then every section loaded',
    setUp: stubTop,
    build: buildCubit,
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(
        cubit.state,
        const HomeState(
          continueWatching: HomeSectionLoaded([continueItem]),
          newEpisodes: HomeSectionLoaded([newEpisode]),
          popular: HomeSectionLoaded([popular]),
          genres: HomeSectionLoaded([genreA, genreB, genreC]),
          genreRows: {
            1: HomeSectionIdle(),
            2: HomeSectionIdle(),
            3: HomeSectionIdle(),
          },
        ),
      );
    },
    expect: () => [const HomeState(), ...List.filled(4, isA<HomeState>())],
  );

  test('TC5: empty and failed results decide the full-page states', () async {
    Future<List<T>> empty<T>() async => <T>[];
    stubTop(
      continueWatching: empty,
      newEpisodes: empty,
      popularTitles: empty,
      genres: empty,
    );
    final emptyCubit = buildCubit();
    addTearDown(emptyCubit.close);
    await emptyCubit.load();
    expect(emptyCubit.state.showEmptyPage, isTrue);
    expect(emptyCubit.state.showFailurePage, isFalse);

    Future<List<T>> offline<T>() async => throw const CatalogNetworkFailure();
    stubTop(
      continueWatching: offline,
      newEpisodes: offline,
      popularTitles: offline,
      genres: offline,
    );
    final failedCubit = buildCubit();
    addTearDown(failedCubit.close);
    await failedCubit.load();
    expect(failedCubit.state.showFailurePage, isTrue);
    expect(failedCubit.state.firstFailure, const CatalogNetworkFailure());

    stubTop(
      continueWatching: empty,
      newEpisodes: empty,
      popularTitles: empty,
      genres: () async => [genreA, genreB],
    );
    stubGenreRow(1, empty);
    stubGenreRow(2, empty);
    final idleCubit = buildCubit();
    addTearDown(idleCubit.close);
    await idleCubit.load();
    expect(idleCubit.state.showEmptyPage, isFalse);
    expect(idleCubit.state.showFailurePage, isFalse);

    await idleCubit.loadGenreRow(1);
    await idleCubit.loadGenreRow(2);
    expect(idleCubit.state.showEmptyPage, isTrue);
  });

  test('TC6: retry reloads only the failed popular row', () async {
    stubTop(popularTitles: () async => throw const CatalogNetworkFailure());
    final cubit = buildCubit();
    addTearDown(cubit.close);

    await cubit.load();

    expect(
      cubit.state.popular,
      const HomeSectionFailed<HomeTitle>(CatalogNetworkFailure()),
    );
    expect(
      cubit.state.newEpisodes,
      const HomeSectionLoaded<NewEpisode>([newEpisode]),
    );

    when(() => getPopularTitles()).thenAnswer((_) async => [popular]);
    await cubit.retry();

    expect(cubit.state.popular, const HomeSectionLoaded<HomeTitle>([popular]));
    verify(() => getContinueWatching()).called(1);
    verify(() => getNewEpisodes()).called(1);
    verify(() => getCatalogGenres()).called(1);
  });

  test('TC7: refreshContinueWatching reloads only that section', () async {
    stubTop(continueWatching: () async => []);
    final cubit = buildCubit();
    addTearDown(cubit.close);
    await cubit.load();

    const resumed = ContinueWatchingItem(
      titleId: 5,
      type: TitleType.series,
      title: 'Новое',
      episodeId: 12,
      seasonNumber: 1,
      episodeNumber: 1,
      positionSec: 95,
    );
    when(() => getContinueWatching()).thenAnswer((_) async => [resumed]);
    final states = <HomeState>[];
    final subscription = cubit.stream.listen(states.add);

    await cubit.refreshContinueWatching();
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();

    expect(states.map((s) => s.continueWatching), const [
      HomeSectionLoading<ContinueWatchingItem>(),
      HomeSectionLoaded<ContinueWatchingItem>([resumed]),
    ]);
    verify(() => getContinueWatching()).called(2);
    verify(() => getNewEpisodes()).called(1);
    verify(() => getPopularTitles()).called(1);
    verify(() => getCatalogGenres()).called(1);
  });

  test('TC20: a slower earlier continue-watching result never overwrites a '
      'newer refresh', () async {
    final slow = Completer<List<ContinueWatchingItem>>();
    stubTop(continueWatching: () => slow.future);
    final cubit = buildCubit();
    addTearDown(cubit.close);
    final loading = cubit.load();

    when(() => getContinueWatching()).thenAnswer((_) async => []);
    await cubit.refreshContinueWatching();
    slow.complete(const [
      ContinueWatchingItem(
        titleId: 3,
        type: TitleType.movie,
        title: 'Чужой прогресс',
        positionSec: 40,
      ),
    ]);
    await loading;

    expect(
      cubit.state.continueWatching,
      const HomeSectionLoaded<ContinueWatchingItem>([]),
    );
  });
}
