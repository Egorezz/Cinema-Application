import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_episode_picker.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_season_chip.dart';
import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/entities/episode_progress.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockEpisodePickerCubit extends MockCubit<EpisodePickerState>
    implements EpisodePickerCubit;

void main() {
  const current = Episode(
    id: 5,
    seasonNumber: 1,
    episodeNumber: 1,
    isAired: true,
    name: 'Очень длинное название серии, которое не помещается в одну строку',
    runtimeMinutes: 45,
  );
  const started = Episode(
    id: 6,
    seasonNumber: 1,
    episodeNumber: 2,
    isAired: true,
    progress: EpisodeProgress(
      positionSec: 60,
      durationSec: 600,
      isFinished: false,
    ),
  );
  const finished = Episode(
    id: 7,
    seasonNumber: 1,
    episodeNumber: 3,
    isAired: true,
    progress: EpisodeProgress(
      positionSec: 600,
      durationSec: 600,
      isFinished: true,
    ),
  );
  const unaired = Episode(
    id: 8,
    seasonNumber: 1,
    episodeNumber: 4,
    isAired: false,
  );

  EpisodePickerState opened({
    List<Episode> episodes = const [current, started, finished, unaired],
    List<int> seasonNumbers = const [1, 2, 3, 4, 5, 0],
  }) => EpisodePickerState(
    isOpen: true,
    status: EpisodePickerStatus.success,
    seasonNumbers: seasonNumbers,
    selectedSeason: 1,
    episodes: episodes,
  );

  late _MockEpisodePickerCubit cubit;

  setUp(() => cubit = _MockEpisodePickerCubit());

  Future<GoRouter> pumpPicker(
    WidgetTester tester,
    EpisodePickerState state, {
    Size size = const Size(1280, 720),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      cubit,
      const Stream<EpisodePickerState>.empty(),
      initialState: state,
    );
    final router = GoRouter(
      initialLocation: '/watch/5',
      routes: [
        GoRoute(
          path: AppRoutes.watchEpisode,
          builder: (context, routeState) =>
              BlocProvider<EpisodePickerCubit>.value(
                value: cubit,
                child: const Scaffold(
                  body: PlayerEpisodePicker(currentEpisodeId: 5),
                ),
              ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        key: UniqueKey(),
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    );
    await tester.pump();
    return router;
  }

  Finder tile(int id) => find.byKey(Key('episode_picker_item_$id'));

  final side = find.byKey(const Key('episode_picker_side'));
  final sheet = find.byKey(const Key('episode_picker_sheet'));

  testWidgets('TC217: while another season loads the shown episodes stay '
      'untappable instead of a spinner', (tester) async {
    await pumpPicker(
      tester,
      const EpisodePickerState(
        isOpen: true,
        seasonNumbers: [1, 2],
        selectedSeason: 2,
        episodes: [current, started],
      ),
    );

    expect(tile(6), findsOneWidget);
    expect(find.byKey(const Key('episode_picker_loading')), findsNothing);

    await tester.tap(tile(6), warnIfMissed: false);

    verifyNever(() => cubit.dismiss());
  });

  testWidgets('TC208: the picker is a side panel from 600 px and a sheet '
      'below, small screens do not overflow', (tester) async {
    for (final size in const [Size(1280, 720), Size(700, 900)]) {
      await pumpPicker(tester, opened(), size: size);

      expect(side, findsOneWidget);
      expect(sheet, findsNothing);
      expect(tester.getRect(side).right, size.width);
    }

    await pumpPicker(tester, opened(), size: const Size(360, 640));

    expect(sheet, findsOneWidget);
    expect(side, findsNothing);
    expect(tester.getRect(sheet).bottom, 640);

    const failed = EpisodePickerState(
      isOpen: true,
      status: EpisodePickerStatus.failure,
      seasonNumbers: [1, 2],
      selectedSeason: 1,
      failure: TitleNetworkFailure(),
    );
    for (final size in const [Size(360, 640), Size(640, 360)]) {
      for (final state in [opened(), failed]) {
        await pumpPicker(tester, state, size: size);

        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('TC209: tiles show progress, watched and unaired states and the '
      'current episode, one season hides the season row', (tester) async {
    await pumpPicker(tester, opened());

    expect(find.byKey(const Key('episode_picker_progress_6')), findsOneWidget);
    expect(find.byKey(const Key('episode_picker_progress_7')), findsNothing);
    expect(
      find.descendant(of: tile(7), matching: find.text(TitleStrings.watched)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: tile(8),
        matching: find.text(TitleStrings.comingSoon),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<InkWell>(
            find.descendant(of: tile(8), matching: find.byType(InkWell)),
          )
          .onTap,
      isNull,
    );
    expect(tester.getSemantics(tile(5)), isSemantics(isSelected: true));
    expect(tester.getSemantics(tile(6)), isSemantics(isSelected: false));
    expect(find.byKey(const Key('episode_picker_season_2')), findsOneWidget);

    await pumpPicker(tester, opened(seasonNumbers: const [1]));

    expect(find.byType(PlayerSeasonChip), findsNothing);
  });

  testWidgets('TC219: the season row opens on the selected season and scrolls '
      'by mouse drag', (tester) async {
    await pumpPicker(
      tester,
      EpisodePickerState(
        isOpen: true,
        status: EpisodePickerStatus.success,
        seasonNumbers: [for (var number = 1; number <= 12; number++) number],
        selectedSeason: 10,
        episodes: const [current],
      ),
    );
    await tester.pump();
    Finder chip(int number) =>
        find.byKey(Key('episode_picker_season_$number')).hitTestable();

    expect(chip(10), findsOneWidget);
    expect(chip(1), findsNothing);

    await tester.drag(
      chip(10),
      const Offset(2000, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();

    expect(chip(1), findsOneWidget);
  });

  testWidgets('TC210: the current episode is visible when the picker opens', (
    tester,
  ) async {
    await pumpPicker(
      tester,
      opened(
        episodes: [
          for (var number = 1; number <= 20; number++)
            Episode(
              id: number == 15 ? 5 : 100 + number,
              seasonNumber: 1,
              episodeNumber: number,
              isAired: true,
            ),
        ],
      ),
    );

    expect(tile(5).hitTestable(), findsOneWidget);
    expect(tile(101), findsNothing);
  });

  testWidgets('TC211: another episode closes the picker and opens its URL, '
      'the current one only closes the picker', (tester) async {
    final router = await pumpPicker(tester, opened());

    await tester.tap(tile(5));
    await tester.pump();

    verify(() => cubit.dismiss()).called(1);
    expect(router.state.uri.path, '/watch/5');

    await tester.tap(tile(6));
    await tester.pump();

    verify(() => cubit.dismiss()).called(1);
    expect(router.state.uri.path, '/watch/6');
  });
}
