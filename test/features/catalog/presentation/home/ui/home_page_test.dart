import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/l10n/catalog_strings.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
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
import 'package:cinema_app/features/catalog/presentation/home/ui/home_page.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/widgets/home_carousel.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/widgets/home_carousel_skeleton.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/widgets/home_row_error.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/fake_home_repository.dart';

class _MockHomeCubit extends MockCubit<HomeState> implements HomeCubit;

void main() {
  const drama = CatalogGenre(id: 18, name: 'Драма');
  const comedy = CatalogGenre(id: 35, name: 'Комедия');
  const popularTitle = HomeTitle(
    id: 9,
    type: TitleType.movie,
    title: 'Хит',
    year: 2024,
  );
  const dramaTitle = HomeTitle(
    id: 21,
    type: TitleType.series,
    title: 'Драма-сериал',
  );
  const newEpisode = NewEpisode(
    episodeId: 70,
    titleId: 2,
    title: 'Новый сериал',
    seasonNumber: 2,
    episodeNumber: 4,
  );
  const continueSeries = ContinueWatchingItem(
    titleId: 5,
    type: TitleType.series,
    title: 'Начатый сериал',
    episodeId: 12,
    seasonNumber: 1,
    episodeNumber: 3,
    positionSec: 95,
  );
  const continueMovie = ContinueWatchingItem(
    titleId: 3,
    type: TitleType.movie,
    title: 'Начатый фильм',
    positionSec: 40,
  );

  late _MockHomeCubit cubit;

  setUp(() {
    cubit = _MockHomeCubit();
    when(() => cubit.loadGenreRow(any())).thenAnswer((_) async {});
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  void setSurface(WidgetTester tester, Size size) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  GoRouter buildRouter(Widget home) => GoRouter(
    routes: [
      GoRoute(path: AppRoutes.home, builder: (context, state) => home),
      GoRoute(
        path: AppRoutes.title,
        builder: (context, state) => const Text('title page'),
      ),
      GoRoute(
        path: AppRoutes.watchMovie,
        builder: (context, state) => const Text('movie page'),
      ),
      GoRoute(
        path: AppRoutes.watchEpisode,
        builder: (context, state) => const Text('episode page'),
      ),
      GoRoute(
        path: AppRoutes.about,
        builder: (context, state) => const Text('about page'),
      ),
    ],
  );

  Future<GoRouter> pumpHome(
    WidgetTester tester,
    HomeState state, {
    Size size = const Size(1280, 3000),
  }) async {
    setSurface(tester, size);
    when(() => cubit.state).thenReturn(state);
    final router = buildRouter(
      BlocProvider<HomeCubit>.value(value: cubit, child: const HomePage()),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    return router;
  }

  testWidgets('TC8: loading rows show skeletons of the poster card size', (
    tester,
  ) async {
    await pumpHome(tester, const HomeState(), size: const Size(1280, 800));

    expect(find.byType(HomeCarouselSkeleton), findsWidgets);
    expect(find.byType(PosterCard), findsNothing);

    await pumpHome(
      tester,
      const HomeState(
        continueWatching: HomeSectionLoaded([]),
        popular: HomeSectionLoaded([popularTitle]),
      ),
      size: const Size(1280, 800),
    );

    expect(
      tester.getSize(find.byType(PosterCardSkeleton).first),
      tester.getSize(find.byType(PosterCard).first),
    );
  });

  testWidgets('TC9: rows appear in order and cards open their targets', (
    tester,
  ) async {
    const state = HomeState(
      continueWatching: HomeSectionLoaded([continueSeries, continueMovie]),
      newEpisodes: HomeSectionLoaded([newEpisode]),
      popular: HomeSectionLoaded([popularTitle]),
      genres: HomeSectionLoaded([drama, comedy]),
      genreRows: {
        18: HomeSectionLoaded([dramaTitle]),
        35: HomeSectionLoaded([popularTitle]),
      },
    );

    final router = await pumpHome(tester, state);

    final rowTops = [
      CatalogStrings.continueWatching,
      CatalogStrings.newEpisodes,
      CatalogStrings.popular,
      drama.name,
      comedy.name,
    ].map((title) => tester.getTopLeft(find.text(title)).dy).toList();
    expect(rowTops, [...rowTops]..sort());

    for (final (key, location) in const [
      ('home_item_popular_9', '/title/9'),
      ('home_item_genre18_21', '/title/21'),
      ('home_item_new_70', '/title/2?season=2'),
      ('home_item_continue_5', '/watch/12?t=95'),
      ('home_item_continue_3', '/watch/movie/3?t=40'),
    ]) {
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), location);
    }
  });

  testWidgets('TC10: empty rows are hidden and full-page states replace the '
      'rows', (tester) async {
    await pumpHome(
      tester,
      const HomeState(
        continueWatching: HomeSectionLoaded([]),
        newEpisodes: HomeSectionLoaded([]),
        popular: HomeSectionLoaded([popularTitle]),
        genres: HomeSectionLoaded([]),
      ),
    );
    expect(find.text(CatalogStrings.continueWatching), findsNothing);
    expect(find.text(CatalogStrings.newEpisodes), findsNothing);
    expect(find.text(CatalogStrings.popular), findsOneWidget);

    await pumpHome(
      tester,
      const HomeState(
        continueWatching: HomeSectionLoaded([]),
        newEpisodes: HomeSectionLoaded([]),
        popular: HomeSectionLoaded([]),
        genres: HomeSectionLoaded([]),
      ),
    );
    expect(find.byType(EmptyView), findsOneWidget);
    expect(find.text(AppStrings.aboutLink), findsOneWidget);

    await pumpHome(
      tester,
      const HomeState(
        continueWatching: HomeSectionFailed(CatalogNetworkFailure()),
        newEpisodes: HomeSectionFailed(CatalogNetworkFailure()),
        popular: HomeSectionFailed(CatalogNetworkFailure()),
        genres: HomeSectionFailed(CatalogNetworkFailure()),
      ),
    );
    expect(find.byType(OfflineView), findsOneWidget);
    await tester.tap(find.text(AppStrings.retry));
    verify(() => cubit.retry()).called(1);
  });

  testWidgets('TC11: failed rows show an inline error, other rows stay', (
    tester,
  ) async {
    await pumpHome(
      tester,
      const HomeState(
        continueWatching: HomeSectionLoaded([]),
        newEpisodes: HomeSectionLoaded([newEpisode]),
        popular: HomeSectionFailed(CatalogNetworkFailure()),
        genres: HomeSectionLoaded([drama, comedy]),
        genreRows: {
          18: HomeSectionLoaded([dramaTitle]),
          35: HomeSectionFailed(CatalogUnknownFailure()),
        },
      ),
    );

    expect(find.widgetWithText(HomeRowError, CatalogStrings.popular), findsOne);
    expect(find.widgetWithText(HomeRowError, comedy.name), findsOneWidget);
    expect(find.widgetWithText(HomeCarousel, drama.name), findsOneWidget);
    expect(find.text(CatalogStrings.rowOffline), findsOneWidget);
    expect(find.text(CatalogStrings.rowError), findsOneWidget);

    await tester.tap(find.text(AppStrings.retry).first);
    verify(() => cubit.retry()).called(1);

    await pumpHome(
      tester,
      const HomeState(
        continueWatching: HomeSectionLoaded([]),
        newEpisodes: HomeSectionLoaded([newEpisode]),
        popular: HomeSectionLoaded([popularTitle]),
        genres: HomeSectionFailed(CatalogUnknownFailure()),
      ),
    );
    expect(find.byType(HomeRowError), findsOneWidget);
    expect(find.widgetWithText(HomeRowError, CatalogStrings.genres), findsOne);
  });

  testWidgets('TC18: genre rows request their titles only near the viewport, '
      'once each', (tester) async {
    setSurface(tester, const Size(1280, 800));
    final genres = [
      for (var id = 1; id <= 12; id++) CatalogGenre(id: id, name: 'Жанр $id'),
    ];
    final repository = FakeHomeRepository(
      popularResult: const [popularTitle],
      genresResult: genres,
      genreRowsResult: {
        for (final genre in genres)
          genre.id: [
            for (var i = 0; i < 3; i++)
              HomeTitle(
                id: genre.id * 100 + i,
                type: TitleType.movie,
                title: 'Тайтл ${genre.id}-$i',
              ),
          ],
      },
    );
    final realCubit = HomeCubit(
      getContinueWatching: GetContinueWatching(repository: repository),
      getNewEpisodes: GetNewEpisodes(repository: repository),
      getPopularTitles: GetPopularTitles(repository: repository),
      getCatalogGenres: GetCatalogGenres(repository: repository),
    );
    addTearDown(realCubit.close);
    unawaited(realCubit.load());
    final router = buildRouter(
      BlocProvider<HomeCubit>.value(value: realCubit, child: const HomePage()),
    );
    addTearDown(router.dispose);

    Future<void> settleFrames() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await settleFrames();
    await settleFrames();

    final calls = repository.genreRowCalls;
    expect(calls[1], 1);
    expect(calls[12], isNull);
    expect(calls.values.fold<int>(0, (sum, c) => sum + c), lessThan(12));

    final scrollable = find
        .descendant(
          of: find.byKey(const Key('home_scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('genre_row_12')),
      300,
      scrollable: scrollable,
    );
    await settleFrames();
    expect(calls[12], 1);

    await tester.drag(scrollable, const Offset(0, 20000));
    await settleFrames();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('genre_row_12')),
      300,
      scrollable: scrollable,
    );
    await settleFrames();

    expect(calls.values.every((c) => c == 1), isTrue);
    expect(calls.length, 12);
  });
}
