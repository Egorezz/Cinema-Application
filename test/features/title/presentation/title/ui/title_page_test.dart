import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/entities/link_share_outcome.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/usecases/share_link.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_state.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_share_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_state.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_state.dart';
import 'package:cinema_app/features/title/presentation/title/ui/title_page.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_poster.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/fake_link_share_service.dart';

class _MockTitleCubit extends MockCubit<TitleState> implements TitleCubit;

class _MockEpisodesCubit extends MockCubit<EpisodesState>
    implements EpisodesCubit;

class _MockWatchButtonCubit extends MockCubit<WatchButtonState>
    implements WatchButtonCubit;

void main() {
  const full = TitleDetails(
    id: 7,
    type: TitleType.series,
    title: 'Тьма',
    originalTitle: 'Dark',
    overview: 'Пропажа детей в маленьком городе.',
    posterPath: '/poster.jpg',
    backdropPath: '/backdrop.jpg',
    year: 2017,
    rating: 8,
    genres: ['Драма', 'Триллер'],
  );

  late _MockTitleCubit cubit;
  late _MockEpisodesCubit episodesCubit;
  late List<(int, int)> episodeRequests;
  late _MockWatchButtonCubit watchButtonCubit;
  late List<(int, TitleType)> watchRequests;
  late FakeLinkShareService shareService;

  setUp(() {
    shareService = FakeLinkShareService();
    cubit = _MockTitleCubit();
    when(() => cubit.retry()).thenAnswer((_) async {});
    episodesCubit = _MockEpisodesCubit();
    when(() => episodesCubit.state).thenReturn(
      const EpisodesState(
        status: EpisodesStatus.success,
        episodes: [
          Episode(id: 21, seasonNumber: 2, episodeNumber: 1, isAired: true),
        ],
      ),
    );
    when(() => episodesCubit.load()).thenAnswer((_) async {});
    episodeRequests = [];
    watchButtonCubit = _MockWatchButtonCubit();
    when(() => watchButtonCubit.state).thenReturn(
      const WatchButtonState(
        status: WatchButtonStatus.success,
        target: MovieWatchTarget(titleId: 7, isContinuation: false),
      ),
    );
    when(() => watchButtonCubit.load()).thenAnswer((_) async {});
    watchRequests = [];
  });

  Future<GoRouter> pumpPage(
    WidgetTester tester,
    TitleState state, {
    Size size = const Size(800, 1200),
    String location = '/title/7',
    ValueListenable<String?>? viewer,
    Widget Function(TitleDetails details)? seriesActionBuilder,
  }) async {
    final viewerId = viewer ?? ValueNotifier<String?>(null);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => cubit.state).thenReturn(state);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, _) => const Text('home'),
        ),
        GoRoute(
          path: AppRoutes.title,
          builder: (context, state) => BlocProvider<TitleCubit>.value(
            value: cubit,
            child: BlocProvider(
              create: (_) =>
                  TitleShareCubit(shareLink: ShareLink(service: shareService)),
              child: ValueListenableBuilder<String?>(
                valueListenable: viewerId,
                builder: (context, id, _) => TitlePage(
                  episodesCubitFactory: (titleId, seasonNumber) {
                    episodeRequests.add((titleId, seasonNumber));
                    return episodesCubit;
                  },
                  watchButtonCubitFactory: (titleId, type) {
                    watchRequests.add((titleId, type));
                    return watchButtonCubit;
                  },
                  seriesActionBuilder: seriesActionBuilder,
                  viewerId: id,
                  selectedSeason: int.tryParse(
                    state.uri.queryParameters[AppRoutes.seasonParam] ?? '',
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    return router;
  }

  const success = TitleState(status: TitleStatus.success, details: full);

  testWidgets('TC14: mobile shows every field with the poster above the '
      'texts', (tester) async {
    await pumpPage(tester, success, size: const Size(360, 800));

    for (final text in [
      'Тьма',
      'Dark',
      '2017',
      '8,0',
      'Драма',
      'Триллер',
      'Пропажа детей в маленьком городе.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    final hero = tester.getRect(find.byKey(const Key('title_hero')));
    final poster = tester.getRect(find.byKey(const Key('title_poster')));
    final name = tester.getRect(find.byKey(const Key('title_name')));
    final overview = tester.getRect(find.byKey(const Key('title_overview')));
    expect(poster.bottom, lessThanOrEqualTo(name.top));
    expect(poster.left, lessThan(name.right));
    expect(name.left, lessThan(poster.right));
    expect(hero.contains(poster.topLeft), isTrue);
    expect(hero.contains(name.bottomRight), isTrue);
    expect(overview.top, greaterThanOrEqualTo(hero.bottom));
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(768, 1024), Size(1920, 1080)]) {
    testWidgets('TC15: at ${size.width.toInt()} px the poster is left of the '
        'texts inside a full-width hero', (tester) async {
      await pumpPage(tester, success, size: size);

      final hero = tester.getRect(find.byKey(const Key('title_hero')));
      final poster = tester.getRect(find.byKey(const Key('title_poster')));
      final name = tester.getRect(find.byKey(const Key('title_name')));
      final overview = tester.getRect(find.byKey(const Key('title_overview')));
      expect(poster.right, lessThanOrEqualTo(name.left));
      expect(hero.contains(poster.topLeft), isTrue);
      expect(hero.contains(name.bottomRight), isTrue);
      expect(hero.width, size.width);
      expect(overview.top, greaterThanOrEqualTo(hero.bottom));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('TC16: missing optional values are hidden and the poster '
      'falls back to the placeholder', (tester) async {
    await pumpPage(
      tester,
      const TitleState(
        status: TitleStatus.success,
        details: TitleDetails(id: 7, type: TitleType.movie, title: 'Тьма'),
      ),
    );

    for (final key in [
      'title_year',
      'title_rating',
      'title_overview',
      'title_genres',
      'title_backdrop',
    ]) {
      expect(find.byKey(Key(key)), findsNothing, reason: key);
    }
    expect(find.text('Dark'), findsNothing);
    expect(find.byKey(const Key('title_hero')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('title_poster')),
        matching: find.byType(PosterPlaceholder),
      ),
      findsOneWidget,
    );
  });

  testWidgets('TC26: a long title and many genres do not overflow on mobile', (
    tester,
  ) async {
    final genres = [for (var i = 1; i <= 8; i++) 'Жанр номер $i'];
    await pumpPage(
      tester,
      TitleState(
        status: TitleStatus.success,
        details: TitleDetails(
          id: 7,
          type: TitleType.series,
          title: List.filled(120, 'Я').join(),
          genres: genres,
        ),
      ),
      size: const Size(360, 800),
    );

    for (final genre in genres) {
      expect(find.text(genre), findsOneWidget, reason: genre);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('TC17: loading shows the header skeleton', (tester) async {
    await pumpPage(tester, const TitleState());

    expect(find.byKey(const Key('title_header_skeleton')), findsOneWidget);
  });

  testWidgets('TC27: the skeleton poster has the real poster width on '
      'mobile', (tester) async {
    await pumpPage(tester, const TitleState(), size: const Size(360, 800));

    expect(
      tester.getSize(find.byKey(const Key('title_poster_skeleton'))).width,
      TitlePoster.widthOf(ScreenSize.mobile),
    );
  });

  testWidgets('TC28: a backdrop that fails to load keeps the dark hero '
      'instead of the poster placeholder', (tester) async {
    await pumpPage(tester, success);
    await tester.pumpAndSettle();

    final backdrop = find.byKey(const Key('title_backdrop'));
    expect(
      find.descendant(of: backdrop, matching: find.byType(PosterPlaceholder)),
      findsNothing,
    );
    expect(
      find.descendant(
        of: backdrop,
        matching: find.byKey(const Key('title_backdrop_fallback')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('TC18: an unknown failure shows the error view and retries', (
    tester,
  ) async {
    await pumpPage(
      tester,
      const TitleState(
        status: TitleStatus.failure,
        failure: TitleUnknownFailure(),
      ),
    );

    expect(find.byType(ErrorView), findsOneWidget);
    await tester.tap(find.text(AppStrings.retry));
    verify(() => cubit.retry()).called(1);
  });

  testWidgets('TC19: a network failure shows the offline view', (tester) async {
    await pumpPage(
      tester,
      const TitleState(
        status: TitleStatus.failure,
        failure: TitleNetworkFailure(),
      ),
    );

    expect(find.byType(OfflineView), findsOneWidget);
  });

  testWidgets('TC20: not found offers a way home', (tester) async {
    final router = await pumpPage(
      tester,
      const TitleState(status: TitleStatus.notFound),
    );

    expect(find.byKey(const Key('title_not_found')), findsOneWidget);
    await tester.tap(find.text(AppStrings.toHome));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), AppRoutes.home);
    expect(find.text('home'), findsOneWidget);
  });

  TitleState series(List<int> seasons, {TitleType type = TitleType.series}) =>
      TitleState(
        status: TitleStatus.success,
        details: TitleDetails(
          id: 7,
          type: type,
          title: 'Тьма',
          seasonNumbers: seasons,
        ),
      );

  const dropdown = Key('season_dropdown');

  String? selectedTab(WidgetTester tester) {
    final bar = tester.widget<TabBar>(find.byType(TabBar));
    final index = bar.controller?.index;
    final tab = index == null ? null : bar.tabs[index];
    return tab is Tab ? tab.text : null;
  }

  String? dropdownText(WidgetTester tester) => tester
      .widget<Text>(
        find.descendant(of: find.byKey(dropdown), matching: find.byType(Text)),
      )
      .data;

  testWidgets('5.3-TC4: up to 6 seasons are tabs in display order and the '
      'season from the URL is selected', (tester) async {
    await pumpPage(
      tester,
      series(const [1, 2, 0]),
      location: '/title/7?season=2',
    );

    for (final label in ['Сезон 1', 'Сезон 2', 'Спецвыпуски']) {
      expect(
        find.descendant(of: find.byType(TabBar), matching: find.text(label)),
        findsOneWidget,
        reason: label,
      );
    }
    expect(selectedTab(tester), 'Сезон 2');
    expect(find.byKey(dropdown), findsNothing);
  });

  testWidgets('5.3-TC5: more than 6 seasons incl. specials is a dropdown, '
      'exactly 6 are tabs', (tester) async {
    await pumpPage(tester, series(const [1, 2, 3, 4, 5, 6, 0]));

    expect(find.byKey(dropdown), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);

    await pumpPage(tester, series(const [1, 2, 3, 4, 5, 0]));

    expect(find.byType(TabBar), findsOneWidget);
    expect(find.byKey(dropdown), findsNothing);
  });

  testWidgets('5.3-TC6: tapping a tab puts the season into the URL without '
      'reloading the page', (tester) async {
    final router = await pumpPage(tester, series(const [1, 2]));

    await tester.tap(find.byKey(const Key('season_tab_2')));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/title/7?season=2');
    expect(selectedTab(tester), 'Сезон 2');
    expect(find.byKey(const Key('title_header')), findsOneWidget);
    expect(find.byKey(const Key('title_header_skeleton')), findsNothing);
    verifyNever(() => cubit.load());
  });

  for (final location in const [
    '/title/7?season=9',
    '/title/7?season=-1',
    '/title/7?season=abc',
  ]) {
    testWidgets('5.3-TC7: $location falls back to the first season and '
        'keeps the URL', (tester) async {
      final router = await pumpPage(
        tester,
        series(const [1, 2]),
        location: location,
      );

      expect(selectedTab(tester), 'Сезон 1');
      expect(router.state.uri.toString(), location);
    });
  }

  testWidgets('5.3-TC10: an outside URL change moves the selected tab '
      'without reloading', (tester) async {
    final router = await pumpPage(
      tester,
      series(const [1, 2]),
      location: '/title/7?season=2',
    );

    router.go('/title/7?season=1');
    await tester.pumpAndSettle();

    expect(selectedTab(tester), 'Сезон 1');
    verifyNever(() => cubit.load());
  });

  testWidgets('5.3-TC11: picking a dropdown season updates the URL and an '
      'outside URL change updates the dropdown', (tester) async {
    final router = await pumpPage(
      tester,
      series(const [1, 2, 3, 4, 5, 6, 7]),
      location: '/title/7?season=1',
    );

    await tester.tap(find.byKey(dropdown));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('season_item_3')));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/title/7?season=3');

    router.go('/title/7?season=5');
    await tester.pumpAndSettle();

    expect(dropdownText(tester), 'Сезон 5');
  });

  testWidgets('5.3-TC8: a movie and a series without seasons show no '
      'picker', (tester) async {
    await pumpPage(tester, series(const [1], type: TitleType.movie));

    expect(find.byKey(const Key('title_season_picker')), findsNothing);

    await pumpPage(tester, series(const []));

    expect(find.byKey(const Key('title_season_picker')), findsNothing);
  });

  testWidgets('TC12: a series loads the episodes of the effective season; a '
      'movie has no episode list', (tester) async {
    await pumpPage(tester, series(const [1, 2]), location: '/title/7?season=2');

    expect(episodeRequests, [(7, 2)]);
    verify(() => episodesCubit.load()).called(1);
    expect(find.byKey(const Key('title_episode_list')), findsOneWidget);
    expect(find.byKey(const Key('episode_card_21')), findsOneWidget);

    await pumpPage(tester, series(const [1], type: TitleType.movie));

    expect(find.byKey(const Key('title_episode_list')), findsNothing);
    expect(episodeRequests, [(7, 2)]);
  });

  testWidgets('TC12a: signing out on the open title page reloads the episodes '
      'so the previous viewer progress is not shown', (tester) async {
    final viewer = ValueNotifier<String?>('user-a');
    addTearDown(viewer.dispose);
    await pumpPage(tester, series(const [1]), viewer: viewer);
    expect(episodeRequests, [(7, 1)]);

    viewer.value = null;
    await tester.pump();

    expect(episodeRequests, [(7, 1), (7, 1)]);
    verify(() => episodesCubit.load()).called(2);
  });

  testWidgets('TC11: the header gets the watch button for the title and '
      'reloads it when the viewer changes', (tester) async {
    final viewer = ValueNotifier<String?>('user-a');
    addTearDown(viewer.dispose);
    await pumpPage(tester, series(const [1]), viewer: viewer);

    expect(watchRequests, [(7, TitleType.series)]);
    expect(
      find.descendant(
        of: find.byKey(const Key('title_header')),
        matching: find.byKey(const Key('title_watch_button')),
      ),
      findsOneWidget,
    );

    viewer.value = null;
    await tester.pump();

    expect(watchRequests, [(7, TitleType.series), (7, TitleType.series)]);
    verify(() => watchButtonCubit.load()).called(2);
  });

  const movie = TitleState(
    status: TitleStatus.success,
    details: TitleDetails(id: 42, type: TitleType.movie, title: 'Синтел'),
  );
  const shareButton = Key('title_share_button');

  Future<void> tapShare(WidgetTester tester) async {
    await tester.tap(find.byKey(shareButton));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('5.6-TC9: share sends the title link and shows the outcome', (
    tester,
  ) async {
    await pumpPage(tester, movie, location: '/title/42');

    await tapShare(tester);

    expect(shareService.calls, [(title: 'Синтел', path: '/title/42')]);
    expect(find.text(TitleStrings.linkCopied), findsOneWidget);

    shareService.outcome = LinkShareOutcome.failed;
    await tapShare(tester);

    expect(find.text(TitleStrings.shareFailed), findsOneWidget);

    ScaffoldMessenger.of(tester.element(find.byKey(const Key('title_page'))))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();
    shareService.outcome = LinkShareOutcome.cancelled;
    await tapShare(tester);

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('5.6-TC9a: without a watch button the share button is the only '
      'action and starts at the title info edge', (tester) async {
    when(() => watchButtonCubit.state)
        .thenReturn(const WatchButtonState(status: WatchButtonStatus.failure));
    await pumpPage(
      tester,
      movie,
      location: '/title/42',
      size: const Size(1280, 900),
    );

    expect(find.byKey(shareButton), findsOneWidget);
    expect(find.byKey(const Key('title_watch_button')), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(shareButton)).dx,
      tester.getTopLeft(find.byKey(const Key('title_info'))).dx,
    );
  });

  for (final (location, expected) in const [
    ('/title/42?season=2', '/title/42?season=2'),
    ('/title/42?season=5', '/title/42'),
    ('/title/42', '/title/42'),
  ]) {
    testWidgets('5.6-TC10: a series on $location shares $expected', (
      tester,
    ) async {
      await pumpPage(
        tester,
        const TitleState(
          status: TitleStatus.success,
          details: TitleDetails(
            id: 42,
            type: TitleType.series,
            title: 'Тьма',
            seasonNumbers: [1, 2],
          ),
        ),
        location: location,
      );

      await tapShare(tester);

      expect(shareService.calls.single.path, expected);
    });
  }

  testWidgets('7.8-TC17: the series action is shown in the header for a series '
      'and never built for a movie', (tester) async {
    final built = <TitleDetails>[];
    Widget buildAction(TitleDetails details) {
      built.add(details);
      return const SizedBox(key: Key('series_action'));
    }

    await pumpPage(tester, movie, seriesActionBuilder: buildAction);

    expect(built, isEmpty);

    await pumpPage(tester, success, seriesActionBuilder: buildAction);

    expect(
      find.descendant(
        of: find.byKey(const Key('title_header')),
        matching: find.byKey(const Key('series_action')),
      ),
      findsOneWidget,
    );
    expect(built.toSet(), {full});
  });
}
