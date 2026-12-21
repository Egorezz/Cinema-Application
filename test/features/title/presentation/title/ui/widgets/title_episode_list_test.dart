import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/entities/episode_progress.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_state.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_episode_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockEpisodesCubit extends MockCubit<EpisodesState>
    implements EpisodesCubit;

void main() {
  late _MockEpisodesCubit cubit;

  setUp(() {
    cubit = _MockEpisodesCubit();
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  Future<GoRouter> pumpList(
    WidgetTester tester,
    EpisodesState state, {
    Size size = const Size(360, 800),
    ValueNotifier<bool>? signedIn,
  }) async {
    final session = signedIn ?? ValueNotifier(true);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => cubit.state).thenReturn(state);
    final router = GoRouter(
      initialLocation: '/title/7',
      refreshListenable: session,
      routes: [
        GoRoute(
          path: AppRoutes.title,
          builder: (context, _) => Scaffold(
            body: CustomScrollView(
              slivers: [
                BlocProvider<EpisodesCubit>.value(
                  value: cubit,
                  child: const TitleEpisodeList(),
                ),
              ],
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.watchEpisode,
          redirect: (context, state) => session.value
              ? null
              : Uri(
                  path: AppRoutes.login,
                  queryParameters: {AppRoutes.returnToParam: '${state.uri}'},
                ).toString(),
          builder: (context, _) => const Scaffold(body: Text('player')),
        ),
        GoRoute(
          path: AppRoutes.login,
          redirect: (context, state) => session.value
              ? state.uri.queryParameters[AppRoutes.returnToParam]
              : null,
          builder: (context, _) => const Scaffold(body: Text('login')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    return router;
  }

  EpisodesState success(List<Episode> episodes) =>
      EpisodesState(status: EpisodesStatus.success, episodes: episodes);

  testWidgets('TC8: tapping an aired episode opens its player', (tester) async {
    final router = await pumpList(
      tester,
      success(const [
        Episode(id: 42, seasonNumber: 1, episodeNumber: 1, isAired: true),
      ]),
    );

    await tester.tap(find.byKey(const Key('episode_card_42')));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/watch/42');
    expect(find.text('player'), findsOneWidget);
  });

  testWidgets('TC8a: a guest is sent to login and lands on the player after '
      'signing in', (tester) async {
    final signedIn = ValueNotifier(false);
    addTearDown(signedIn.dispose);
    final router = await pumpList(
      tester,
      success(const [
        Episode(id: 42, seasonNumber: 1, episodeNumber: 1, isAired: true),
      ]),
      signedIn: signedIn,
    );

    await tester.tap(find.byKey(const Key('episode_card_42')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.login);

    signedIn.value = true;
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/watch/42');
    expect(find.text('player'), findsOneWidget);
  });

  testWidgets('TC9: unaired episodes show their release badge and do not '
      'open the player', (tester) async {
    final router = await pumpList(
      tester,
      success([
        Episode(
          id: 1,
          seasonNumber: 1,
          episodeNumber: 1,
          isAired: false,
          airDate: DateTime.utc(2027, 1, 5),
          airsInCurrentYear: false,
        ),
        const Episode(id: 2, seasonNumber: 1, episodeNumber: 2, isAired: false),
        Episode(
          id: 3,
          seasonNumber: 1,
          episodeNumber: 3,
          isAired: false,
          airDate: DateTime.utc(2026, 12, 25),
        ),
      ]),
      size: const Size(800, 1200),
    );

    expect(
      find.descendant(
        of: find.byKey(const Key('episode_unaired_1')),
        matching: find.text('Выйдет 05.01.2027'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('episode_unaired_3')),
        matching: find.text('Выйдет 25.12'),
      ),
      findsOneWidget,
    );
    expect(find.text('05.01.2027'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('episode_unaired_2')),
        matching: find.text('Скоро'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('episode_card_1')));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/title/7');
  });

  testWidgets('TC10: the watched badge marks only a finished episode and the '
      'bar only a started one', (tester) async {
    await pumpList(
      tester,
      success(const [
        Episode(
          id: 1,
          seasonNumber: 1,
          episodeNumber: 1,
          isAired: true,
          progress: EpisodeProgress(
            positionSec: 1200,
            durationSec: 1200,
            isFinished: true,
          ),
        ),
        Episode(
          id: 2,
          seasonNumber: 1,
          episodeNumber: 2,
          isAired: true,
          progress: EpisodeProgress(
            positionSec: 600,
            durationSec: 1200,
            isFinished: false,
          ),
        ),
        Episode(id: 3, seasonNumber: 1, episodeNumber: 3, isAired: true),
        Episode(
          id: 4,
          seasonNumber: 1,
          episodeNumber: 4,
          isAired: true,
          progress: EpisodeProgress(
            positionSec: 0,
            durationSec: 1200,
            isFinished: false,
          ),
        ),
      ]),
      size: const Size(1280, 1200),
    );

    expect(find.byKey(const Key('episode_watched_1')), findsOneWidget);
    expect(find.byKey(const Key('episode_watched_2')), findsNothing);
    expect(find.byKey(const Key('episode_watched_3')), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const Key('episode_progress_2')),
          )
          .value,
      0.5,
    );
  });

  testWidgets('TC10a: the name falls back to «Серия N» and missing meta '
      'parts are hidden', (tester) async {
    await pumpList(
      tester,
      success([
        Episode(
          id: 1,
          seasonNumber: 1,
          episodeNumber: 1,
          isAired: true,
          name: 'Пилот',
          runtimeMinutes: 45,
          airDate: DateTime.utc(2024, 3, 12),
        ),
        const Episode(id: 3, seasonNumber: 1, episodeNumber: 3, isAired: true),
      ]),
      size: const Size(800, 1200),
    );

    expect(find.text('1. Пилот'), findsOneWidget);
    expect(find.text('45 мин · 12.03.2024'), findsOneWidget);
    final third = find.byKey(const Key('episode_card_3'));
    expect(
      find.descendant(of: third, matching: find.text('Серия 3')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: third, matching: find.textContaining('мин')),
      findsNothing,
    );
    expect(
      find.descendant(of: third, matching: find.textContaining('.20')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('TC11: loading shows skeletons, failure retries, an empty '
      'season says so', (tester) async {
    await pumpList(tester, const EpisodesState());

    expect(
      find.byKey(const Key('episode_card_skeleton')),
      findsAtLeastNWidgets(1),
    );

    await pumpList(
      tester,
      const EpisodesState(
        status: EpisodesStatus.failure,
        failure: TitleUnknownFailure(),
      ),
    );

    await tester.tap(find.text(AppStrings.retry));
    verify(() => cubit.retry()).called(1);
    expect(tester.takeException(), isNull);

    await pumpList(tester, success(const []));

    expect(find.byKey(const Key('episodes_empty')), findsOneWidget);
    expect(find.text('Серий пока нет'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
