import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_state.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/player_page.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_controls_fade.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_surface.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockPlayerCubit extends MockCubit<PlayerState> implements PlayerCubit;

class _MockEpisodePickerCubit extends MockCubit<EpisodePickerState>
    implements EpisodePickerCubit;

class _MockSeekPreviewCubit extends MockCubit<SeekPreviewState>
    implements SeekPreviewCubit;

void main() {
  const playback = PlaybackSnapshot(
    isBuffering: false,
    position: Duration(seconds: 65),
    duration: Duration(seconds: 3725),
    bufferedEnd: Duration(seconds: 100),
  );
  const readyState = PlayerState(status: PlayerReady(), playback: playback);

  late _MockPlayerCubit cubit;
  late _MockEpisodePickerCubit picker;
  late _MockSeekPreviewCubit preview;

  setUpAll(() => registerFallbackValue(Duration.zero));

  setUp(() {
    cubit = _MockPlayerCubit();
    when(() => cubit.viewType).thenReturn('fake-player');
    when(() => cubit.viewParams).thenReturn('fake-player-0');
    when(() => cubit.canControlVolume).thenReturn(true);
    when(() => cubit.canToggleFullscreen).thenReturn(false);
    when(() => cubit.toggleFullscreen()).thenAnswer((_) async {});
    when(() => cubit.togglePlay()).thenAnswer((_) async {});
    when(() => cubit.load()).thenAnswer((_) async {});
    when(() => cubit.seekBackward()).thenAnswer((_) {});
    when(() => cubit.seekForward()).thenAnswer((_) {});
    when(() => cubit.target).thenReturn(const EpisodeTarget(5));
    picker = _MockEpisodePickerCubit();
    whenListen(
      picker,
      const Stream<EpisodePickerState>.empty(),
      initialState: const EpisodePickerState(),
    );
    when(
      () => picker.open(
        titleId: any(named: 'titleId'),
        seasonNumber: any(named: 'seasonNumber'),
      ),
    ).thenAnswer((_) async {});
    when(() => picker.retry()).thenAnswer((_) async {});
    preview = _MockSeekPreviewCubit();
    when(() => preview.viewType).thenReturn('fake-seek-preview');
    when(() => preview.viewParams).thenReturn('fake-seek-preview-0');
    whenListen(
      preview,
      const Stream<SeekPreviewState>.empty(),
      initialState: const SeekPreviewState(),
    );
  });

  Widget buildPage() => MultiBlocProvider(
    providers: [
      BlocProvider<PlayerCubit>.value(value: cubit),
      BlocProvider<EpisodePickerCubit>.value(value: picker),
      BlocProvider<SeekPreviewCubit>.value(value: preview),
    ],
    child: const PlayerPage(),
  );

  Future<GoRouter> pumpRouterPage(
    WidgetTester tester,
    PlayerState state,
  ) async {
    whenListen(cubit, const Stream<PlayerState>.empty(), initialState: state);
    final router = GoRouter(
      initialLocation: '/watch/5',
      routes: [
        GoRoute(
          path: AppRoutes.watchEpisode,
          builder: (context, routeState) => buildPage(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    );
    await tester.pump();
    return router;
  }

  Future<GoRouter> pumpBackRouter(
    WidgetTester tester,
    PlayerState state, {
    required String playerLocation,
  }) async {
    whenListen(cubit, const Stream<PlayerState>.empty(), initialState: state);
    Widget player(BuildContext context, GoRouterState routeState) =>
        buildPage();
    final router = GoRouter(
      initialLocation: '/title/5',
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, routeState) => const Text('home'),
        ),
        GoRoute(
          path: AppRoutes.title,
          builder: (context, routeState) => TextButton(
            key: const Key('open_player'),
            onPressed: () => context.push(playerLocation),
            child: const Text('title'),
          ),
        ),
        GoRoute(path: AppRoutes.watchEpisode, builder: player),
        GoRoute(path: AppRoutes.watchMovie, builder: player),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    );
    await tester.tap(find.byKey(const Key('open_player')));
    await tester.pump();
    await tester.pump();
    return router;
  }

  IconButton episodeButton(WidgetTester tester, String key) =>
      tester.widget<IconButton>(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(IconButton),
        ),
      );

  final prevEpisode = find.byKey(const Key('player_prev_episode_button'));
  final nextEpisode = find.byKey(const Key('player_next_episode_button'));

  Future<void> pumpPage(
    WidgetTester tester,
    PlayerState state, {
    Stream<PlayerState> updates = const Stream<PlayerState>.empty(),
  }) async {
    whenListen(cubit, updates, initialState: state);
    await tester.pumpWidget(
      MaterialApp(key: UniqueKey(), theme: AppTheme.light(), home: buildPage()),
    );
    await tester.pump();
  }

  final seekSlider = find.byKey(const Key('player_seek_slider'));
  final volumeSlider = find.byKey(const Key('player_volume_slider'));
  final playingState = readyState.copyWith(
    playback: playback.copyWith(isPlaying: true),
  );
  const pausedState = readyState;
  final noCursor = find.byWidgetPredicate(
    (widget) =>
        widget is MouseRegion && widget.cursor == SystemMouseCursors.none,
  );

  bool fadeShown(WidgetTester tester, String key) {
    final fade = find.ancestor(
      of: find.byKey(Key(key)),
      matching: find.byType(PlayerControlsFade),
    );
    final ignoring = tester.widget<IgnorePointer>(
      find
          .descendant(of: fade.first, matching: find.byType(IgnorePointer))
          .first,
    );
    return !ignoring.ignoring;
  }

  bool controlsShown(WidgetTester tester) {
    final shown = [
      fadeShown(tester, 'player_controls'),
      fadeShown(tester, 'player_center_play_button'),
      fadeShown(tester, 'player_back_button'),
    ];
    expect(shown.toSet(), hasLength(1));
    return shown.first;
  }

  Future<void> hideControls(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 3));
    expect(controlsShown(tester), isFalse);
  }

  testWidgets('TC12: ready state shows time, seek and buffered values, play '
      'icon and the buffering indicator only while buffering', (tester) async {
    await pumpPage(tester, readyState);

    expect(find.text('1:05 / 1:02:05'), findsOneWidget);
    final slider = tester.widget<Slider>(seekSlider);
    expect(slider.value, 65);
    expect(slider.max, 3725);
    expect(slider.secondaryTrackValue, 100);
    expect(
      find.descendant(
        of: find.byKey(const Key('player_play_button')),
        matching: find.byIcon(Icons.play_arrow),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('player_buffering')), findsNothing);

    await pumpPage(
      tester,
      readyState.copyWith(playback: playback.copyWith(isBuffering: true)),
    );

    expect(find.byKey(const Key('player_buffering')), findsOneWidget);
  });

  Offset besideCenterControls(WidgetTester tester) {
    final area = tester.getRect(find.byKey(const Key('player_video_area')));
    return Offset(area.left + area.width / 8, area.center.dy);
  }

  testWidgets('TC13: mouse on the play button and the video area toggles '
      'play, touch toggles play only on the button; mute button toggles '
      'mute', (tester) async {
    when(() => cubit.canToggleFullscreen).thenReturn(true);
    await pumpPage(tester, readyState);
    final playButton = find.byKey(const Key('player_play_button'));
    final videoPoint = besideCenterControls(tester);

    await tester.tap(playButton, kind: PointerDeviceKind.mouse);

    verify(() => cubit.togglePlay()).called(1);

    await tester.tapAt(videoPoint, kind: PointerDeviceKind.mouse);

    verifyNever(() => cubit.togglePlay());

    await tester.pump(kDoubleTapTimeout);

    verify(() => cubit.togglePlay()).called(1);

    await tester.tap(playButton);
    await tester.tapAt(videoPoint);
    await tester.pump(kDoubleTapTimeout);
    await tester.pump();

    verify(() => cubit.togglePlay()).called(1);

    await tester.tap(find.byKey(const Key('player_mute_button')));

    verify(() => cubit.toggleMute()).called(1);
  });

  testWidgets('TC36: centre controls are visible on open, the centre play '
      'button toggles play, a touch tap on the video hides and shows them, the '
      'bottom bar has no ±10 buttons', (tester) async {
    final centerPlay = find.byKey(const Key('player_center_play_button'));
    final rewind = find.byKey(const Key('player_rewind_button'));
    final forward = find.byKey(const Key('player_forward_button'));
    await pumpPage(tester, playingState);

    expect(centerPlay, findsOneWidget);
    expect(rewind, findsOneWidget);
    expect(forward, findsOneWidget);
    expect(controlsShown(tester), isTrue);
    for (final button in [rewind, forward]) {
      expect(
        find.descendant(
          of: find.byKey(const Key('player_controls')),
          matching: button,
        ),
        findsNothing,
      );
    }

    await tester.tap(centerPlay);

    verify(() => cubit.togglePlay()).called(1);

    final videoPoint = besideCenterControls(tester);
    await tester.tapAt(videoPoint);
    await tester.pump(kDoubleTapTimeout);
    await tester.pump();

    expect(controlsShown(tester), isFalse);

    await tester.tapAt(videoPoint);
    await tester.pump(kDoubleTapTimeout);
    await tester.pump();

    expect(controlsShown(tester), isTrue);
    verifyNever(() => cubit.togglePlay());
  });

  testWidgets('TC30: centre ±10 buttons seek with mouse and touch and show a '
      'hint '
      'that restarts on each tap and hides 800 ms after the last one', (
    tester,
  ) async {
    const halfHint = Duration(milliseconds: 500);
    final backwardHint = find.text(PlayerStrings.seekBackwardHint);
    final forwardHint = find.text(PlayerStrings.seekForwardHint);
    await pumpPage(tester, readyState);

    await tester.tap(
      find.byKey(const Key('player_rewind_button')),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();

    verify(() => cubit.seekBackward()).called(1);
    expect(backwardHint, findsOneWidget);

    await tester.pump(halfHint);
    await tester.tap(find.byKey(const Key('player_forward_button')));
    await tester.pump();

    verify(() => cubit.seekForward()).called(1);
    expect(forwardHint, findsOneWidget);
    expect(backwardHint, findsNothing);

    await tester.pump(halfHint);

    expect(forwardHint, findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('player_seek_hint')), findsNothing);
  });

  testWidgets('TC38: while the duration is unknown the ±10 buttons and the '
      'double-tap neither seek nor show the hint', (tester) async {
    await pumpPage(
      tester,
      readyState.copyWith(playback: playback.copyWith(duration: Duration.zero)),
    );
    final area = tester.getRect(find.byKey(const Key('player_video_area')));
    final rightSide = Offset(area.right - area.width / 8, area.center.dy);

    await tester.tap(find.byKey(const Key('player_forward_button')));
    await tester.pump();
    await tester.tapAt(rightSide);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(rightSide);
    await tester.pump();

    verifyNever(() => cubit.seekForward());
    expect(find.byKey(const Key('player_seek_hint')), findsNothing);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('TC35: touch double-tap on the video halves seeks ∓10 s with a '
      'hint and does not toggle play', (tester) async {
    await pumpPage(tester, readyState);
    final area = tester.getRect(find.byKey(const Key('player_video_area')));

    Future<void> doubleTapAt(Offset position) async {
      await tester.tapAt(position);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(position);
      await tester.pump();
    }

    await doubleTapAt(Offset(area.left + area.width / 4, area.center.dy));

    verify(() => cubit.seekBackward()).called(1);
    expect(find.text(PlayerStrings.seekBackwardHint), findsOneWidget);

    await tester.pump(kDoubleTapTimeout);
    await doubleTapAt(Offset(area.right - area.width / 4, area.center.dy));

    verify(() => cubit.seekForward()).called(1);
    expect(find.text(PlayerStrings.seekForwardHint), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));

    verifyNever(() => cubit.togglePlay());
  });

  for (final size in const [Size(390, 844), Size(844, 390)]) {
    testWidgets('TC37: a phone screen (${size.width.toInt()}x'
        '${size.height.toInt()}) has no ±10 buttons and no volume slider, '
        'keeps the centre play, mute and touch double-tap seek', (
      tester,
    ) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpPage(tester, readyState);

      expect(find.byKey(const Key('player_rewind_button')), findsNothing);
      expect(find.byKey(const Key('player_forward_button')), findsNothing);
      expect(volumeSlider, findsNothing);
      expect(
        find.byKey(const Key('player_center_play_button')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('player_mute_button')), findsOneWidget);

      final area = tester.getRect(find.byKey(const Key('player_video_area')));
      final rightSide = Offset(area.right - area.width / 8, area.center.dy);
      await tester.tapAt(rightSide);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(rightSide);
      await tester.pump();

      verify(() => cubit.seekForward()).called(1);
      expect(find.text(PlayerStrings.seekForwardHint), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
    });
  }

  for (final kind in const [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('TC14: dragging the seek slider (${kind.name}) seeks once on '
        'release, dragging volume sets the volume', (tester) async {
      await pumpPage(tester, readyState);

      await tester.drag(seekSlider, const Offset(80, 0), kind: kind);
      await tester.pump();
      await tester.drag(volumeSlider, const Offset(-30, 0), kind: kind);
      await tester.pump();

      final seeks = verify(() => cubit.seek(captureAny())).captured;
      expect(seeks, hasLength(1));
      final position = seeks.single as Duration;
      expect(position, greaterThanOrEqualTo(Duration.zero));
      expect(position, lessThanOrEqualTo(playback.duration));
      expect(position, isNot(playback.position));
      verify(() => cubit.setVolume(any())).called(greaterThan(0));
    });
  }

  testWidgets('TC15: no sources and failed states, retry reloads', (
    tester,
  ) async {
    await pumpPage(tester, const PlayerState(status: PlayerNoSources()));

    expect(find.text(PlayerStrings.noSources), findsOneWidget);

    await pumpPage(
      tester,
      const PlayerState(status: PlayerFailed(PlayerPlaybackFailure())),
    );

    expect(find.text(PlayerStrings.playbackError), findsOneWidget);
    await tester.tap(find.text(AppStrings.retry));

    verify(() => cubit.load()).called(1);
  });

  testWidgets('TC22: loading shows a progress indicator without controls', (
    tester,
  ) async {
    await pumpPage(tester, const PlayerState());

    expect(find.byKey(const Key('player_loading')), findsOneWidget);
    expect(find.byKey(const Key('player_controls')), findsNothing);
  });

  testWidgets('TC23: an engine without volume control hides the slider and '
      'the mute button', (tester) async {
    final muteButton = find.byKey(const Key('player_mute_button'));
    when(() => cubit.canControlVolume).thenReturn(false);
    await pumpPage(tester, readyState);

    expect(volumeSlider, findsNothing);
    expect(muteButton, findsNothing);

    when(() => cubit.canControlVolume).thenReturn(true);
    await pumpPage(tester, readyState);

    expect(volumeSlider, findsOneWidget);
    expect(muteButton, findsOneWidget);
  });

  testWidgets('TC26: the fullscreen button is shown only when fullscreen '
      'can be toggled and toggles it', (tester) async {
    final fullscreenButton = find.byKey(const Key('player_fullscreen_button'));
    await pumpPage(tester, readyState);

    expect(fullscreenButton, findsNothing);

    when(() => cubit.canToggleFullscreen).thenReturn(true);
    await pumpPage(tester, readyState);
    await tester.tap(fullscreenButton);

    verify(() => cubit.toggleFullscreen()).called(1);
  });

  testWidgets('TC43: the fullscreen button shows the exit icon and tooltip '
      'in fullscreen and the enter ones otherwise', (tester) async {
    final fullscreenButton = find.byKey(const Key('player_fullscreen_button'));
    when(() => cubit.canToggleFullscreen).thenReturn(true);

    await pumpPage(tester, readyState.copyWith(isFullscreen: true));

    expect(
      find.descendant(
        of: fullscreenButton,
        matching: find.byIcon(Icons.fullscreen_exit),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<IconButton>(fullscreenButton).tooltip,
      PlayerStrings.exitFullscreen,
    );

    await pumpPage(tester, readyState);

    expect(
      find.descendant(
        of: fullscreenButton,
        matching: find.byIcon(Icons.fullscreen),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<IconButton>(fullscreenButton).tooltip,
      PlayerStrings.fullscreen,
    );
  });

  testWidgets('TC25: playback updates refresh the controls while the page '
      'keeps its status', (tester) async {
    await pumpPage(
      tester,
      readyState,
      updates: Stream.value(
        readyState.copyWith(
          playback: playback.copyWith(position: const Duration(seconds: 70)),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('1:10 / 1:02:05'), findsOneWidget);
  });

  testWidgets('TC49: while playing, controls hide 3 s after the last activity '
      'together with the cursor', (tester) async {
    await pumpPage(tester, playingState);

    await tester.pump(const Duration(milliseconds: 2900));

    expect(controlsShown(tester), isTrue);
    expect(noCursor, findsNothing);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));

    expect(controlsShown(tester), isFalse);
    expect(noCursor, findsOneWidget);
  });

  testWidgets('TC60: a mouse double click on the video toggles only '
      'fullscreen when it can be toggled, otherwise each click toggles play', (
    tester,
  ) async {
    await pumpPage(tester, readyState);
    final videoPoint = besideCenterControls(tester);

    await tester.tapAt(videoPoint, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(videoPoint, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(seconds: 1));

    verifyNever(() => cubit.toggleFullscreen());
    verify(() => cubit.togglePlay()).called(2);

    when(() => cubit.canToggleFullscreen).thenReturn(true);
    await pumpPage(tester, readyState);
    await tester.tapAt(videoPoint, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(videoPoint, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(seconds: 1));

    verify(() => cubit.toggleFullscreen()).called(1);
    verifyNever(() => cubit.togglePlay());
  });

  testWidgets('TC162: while the mouse rests over the bottom bar the '
      'controls stay, after it moves back to the video they hide in 3 s', (
    tester,
  ) async {
    await pumpPage(tester, playingState);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: besideCenterControls(tester));
    await tester.pump();

    await gesture.moveTo(
      tester.getCenter(find.byKey(const Key('player_controls'))),
    );
    await tester.pump(const Duration(seconds: 10));

    expect(controlsShown(tester), isTrue);

    await gesture.moveTo(besideCenterControls(tester));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));

    expect(controlsShown(tester), isFalse);
  });

  testWidgets('TC61: when the mouse leaves the player while playing the '
      'controls hide after 150 ms, while paused they stay', (tester) async {
    await pumpPage(tester, playingState);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: besideCenterControls(tester));
    await tester.pump();

    await gesture.moveTo(const Offset(-10, -10));
    await tester.pump(const Duration(milliseconds: 149));

    expect(controlsShown(tester), isTrue);

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 300));

    expect(controlsShown(tester), isFalse);

    await pumpPage(tester, pausedState);
    await gesture.moveTo(besideCenterControls(tester));
    await gesture.moveTo(const Offset(-10, -10));
    await tester.pump(const Duration(seconds: 10));

    expect(controlsShown(tester), isTrue);
  });

  testWidgets('TC63: the fullscreen button is flush with the right edge of the '
      'bar panel and the volume slider sits right before it', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => cubit.canToggleFullscreen).thenReturn(true);
    await pumpPage(tester, readyState);

    final panel = tester.getRect(
      find
          .ancestor(
            of: find.byKey(const Key('player_time')),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final fullscreen = tester.getRect(
      find.byKey(const Key('player_fullscreen_button')),
    );
    final slider = tester.getRect(volumeSlider);

    expect(fullscreen.right, closeTo(panel.right, 1));
    expect(fullscreen.left - slider.right, lessThanOrEqualTo(AppSpacing.s + 1));
  });

  testWidgets('TC50: while paused the controls are never hidden', (
    tester,
  ) async {
    await pumpPage(tester, pausedState);

    await tester.pump(const Duration(seconds: 10));

    expect(controlsShown(tester), isTrue);
    expect(noCursor, findsNothing);
  });

  testWidgets('TC51: pausing while the controls are hidden shows them', (
    tester,
  ) async {
    final updates = StreamController<PlayerState>();
    addTearDown(updates.close);
    await pumpPage(tester, playingState, updates: updates.stream);
    await hideControls(tester);

    updates.add(pausedState);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(controlsShown(tester), isTrue);
  });

  testWidgets('TC52: mouse hover shows hidden controls and restarts the '
      'timer', (tester) async {
    await pumpPage(tester, playingState);
    await hideControls(tester);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: Offset.zero);

    await gesture.moveTo(besideCenterControls(tester));
    await tester.pump(const Duration(milliseconds: 300));

    expect(controlsShown(tester), isTrue);
    expect(noCursor, findsNothing);

    await tester.pump(const Duration(milliseconds: 2600));

    expect(controlsShown(tester), isTrue);

    await tester.pump(const Duration(milliseconds: 400));

    expect(controlsShown(tester), isFalse);
  });

  testWidgets('TC53: a touch tap on the video toggles the controls', (
    tester,
  ) async {
    await pumpPage(tester, playingState);
    final videoPoint = besideCenterControls(tester);

    await tester.tapAt(videoPoint);
    await tester.pump(kDoubleTapTimeout);

    expect(controlsShown(tester), isFalse);

    await tester.tapAt(videoPoint);
    await tester.pump(kDoubleTapTimeout);

    expect(controlsShown(tester), isTrue);
    verifyNever(() => cubit.togglePlay());
  });

  testWidgets('TC54: touching the seek slider restarts the hide timer', (
    tester,
  ) async {
    await pumpPage(tester, playingState);
    await tester.pump(const Duration(seconds: 2));

    final gesture = await tester.startGesture(tester.getCenter(seekSlider));
    await tester.pump(const Duration(milliseconds: 1500));
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump(const Duration(milliseconds: 1500));

    expect(controlsShown(tester), isTrue);

    await gesture.moveBy(const Offset(20, 0));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 2900));

    expect(controlsShown(tester), isTrue);

    await tester.pump(const Duration(milliseconds: 400));

    expect(controlsShown(tester), isFalse);
  });

  testWidgets('TC233: hovering the seek bar previews the point under the '
      'mouse without seeking, leaving it hides the preview', (tester) async {
    await pumpPage(tester, readyState);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: besideCenterControls(tester));

    await gesture.moveTo(tester.getCenter(seekSlider));
    await tester.pump();

    final shown =
        verify(() => preview.show(captureAny())).captured.last as Duration;
    expect(
      shown.inMilliseconds,
      closeTo(playback.duration.inMilliseconds / 2, 1000),
    );
    verifyNever(() => preview.hide());

    await gesture.moveTo(besideCenterControls(tester));
    await tester.pump();

    verify(() => preview.hide()).called(1);
    verifyNever(() => cubit.seek(any()));
  });

  for (final kind in const [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('TC234: dragging the thumb (${kind.name}) moves the preview, '
        'release hides it and seeks once', (tester) async {
      await pumpPage(tester, readyState);
      final gesture = await tester.startGesture(
        tester.getCenter(seekSlider),
        kind: kind,
      );
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();
      final first =
          verify(() => preview.show(captureAny())).captured.last as Duration;
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();
      final second =
          verify(() => preview.show(captureAny())).captured.last as Duration;

      expect(second, greaterThan(first));
      if (kind == PointerDeviceKind.mouse) {
        await gesture.moveBy(const Offset(0, -200));
        await tester.pump();
      }
      verifyNever(() => preview.hide());
      verifyNever(() => cubit.seek(any()));

      await gesture.up();
      await tester.pump();

      verifyInOrder([() => preview.hide(), () => cubit.seek(second)]);
      verifyNever(() => cubit.seek(any()));
    });

    testWidgets('TC235: a held thumb (${kind.name}) keeps the controls, after '
        'release they hide in 3 s', (tester) async {
      await pumpPage(tester, playingState);
      final gesture = await tester.startGesture(
        tester.getCenter(seekSlider),
        kind: kind,
      );
      addTearDown(gesture.removePointer);
      await gesture.moveBy(const Offset(30, 0));
      if (kind == PointerDeviceKind.mouse) {
        await gesture.moveTo(besideCenterControls(tester));
      }
      await tester.pump(const Duration(seconds: 10));

      expect(controlsShown(tester), isTrue);

      await gesture.up();
      await tester.pump(const Duration(milliseconds: 2900));

      expect(controlsShown(tester), isTrue);

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));

      expect(controlsShown(tester), isFalse);
    });
  }

  testWidgets('TC246: releasing the mouse over the seek bar keeps the preview '
      'at the cursor until it leaves the bar', (tester) async {
    await pumpPage(tester, readyState);
    final center = tester.getCenter(seekSlider);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: besideCenterControls(tester));
    await gesture.moveTo(center);
    await gesture.down(center);
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    clearInteractions(preview);

    await gesture.up();
    await tester.pump();

    final sought =
        verify(() => cubit.seek(captureAny())).captured.single as Duration;
    final shown =
        verify(() => preview.show(captureAny())).captured.single as Duration;
    expect(shown.inMilliseconds, closeTo(sought.inMilliseconds, 1000));
    verifyNever(() => preview.hide());

    await gesture.moveTo(besideCenterControls(tester));
    await tester.pump();

    verify(() => preview.hide()).called(1);
  });

  testWidgets('TC256: an arrow key after a click and a mouse move does not '
      'bring the preview back to the click', (tester) async {
    await pumpPage(tester, readyState);
    final bar = tester.getRect(seekSlider);
    Offset pointAt(double share) =>
        Offset(bar.left + bar.width * share, bar.center.dy);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: besideCenterControls(tester));
    await gesture.moveTo(pointAt(0.1));
    await gesture.down(pointAt(0.1));
    await gesture.up();
    await gesture.moveTo(pointAt(0.8));
    tester
        .widget<FocusableActionDetector>(
          find.descendant(
            of: seekSlider,
            matching: find.byType(FocusableActionDetector),
          ),
        )
        .focusNode!
        .requestFocus();
    await tester.pump();
    clearInteractions(preview);
    clearInteractions(cubit);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();

    final sought =
        verify(() => cubit.seek(captureAny())).captured.single as Duration;
    final shown = verify(() => preview.show(captureAny())).captured;
    expect(shown.last, sought);
  });

  testWidgets('TC249: a second finger tap on the video while the thumb is '
      'held keeps the controls', (tester) async {
    await pumpPage(tester, playingState);
    final drag = await tester.startGesture(tester.getCenter(seekSlider));
    await drag.moveBy(const Offset(30, 0));
    await tester.pump();

    await tester.tapAt(besideCenterControls(tester), pointer: 99);
    await tester.pump(kDoubleTapTimeout);
    await tester.pump();

    expect(controlsShown(tester), isTrue);

    await drag.up();
    await tester.pump();
  });

  for (final size in const [Size(360, 780), Size(1280, 720)]) {
    testWidgets('TC237:at ${size.width.toInt()}x${size.height.toInt()} the '
        'preview at both ends stays on the screen above the slider', (
      tester,
    ) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final position in [Duration.zero, playback.duration]) {
        whenListen(
          preview,
          const Stream<SeekPreviewState>.empty(),
          initialState: SeekPreviewState(position: position),
        );
        await pumpPage(tester, readyState);

        final rect = tester.getRect(
          find.byKey(const Key('player_seek_preview')),
        );
        final screen = Offset.zero & size;
        expect(screen.expandToInclude(rect), screen);
        expect(rect.bottom, lessThan(tester.getRect(seekSlider).top));
      }
    });
  }

  testWidgets('TC55: a tap where hidden controls were goes to the video and '
      'shows them', (tester) async {
    await pumpPage(tester, playingState);
    final centerPlay = find.byKey(const Key('player_center_play_button'));
    final playPoint = tester.getCenter(centerPlay);
    await hideControls(tester);

    await tester.tapAt(playPoint);
    await tester.pump(kDoubleTapTimeout);

    verifyNever(() => cubit.togglePlay());
    expect(controlsShown(tester), isTrue);
  });

  testWidgets('TC56: exactly one back button in loading, failed and ready '
      'states', (tester) async {
    final backButton = find.byKey(const Key('player_back_button'));
    for (final state in [
      const PlayerState(),
      const PlayerState(status: PlayerFailed(PlayerPlaybackFailure())),
      readyState,
    ]) {
      await pumpPage(tester, state);

      expect(backButton, findsOneWidget);
    }
  });

  testWidgets('TC171: on an episode the bar enables only the existing '
      'neighbour and prev goes to its watch URL', (tester) async {
    final router = await pumpRouterPage(
      tester,
      readyState.copyWith(navigation: const EpisodeNavigation(previousId: 4)),
    );

    expect(
      find.descendant(
        of: find.byKey(const Key('player_controls')),
        matching: prevEpisode,
      ),
      findsOneWidget,
    );
    expect(
      episodeButton(tester, 'player_prev_episode_button').onPressed,
      isNotNull,
    );
    expect(
      episodeButton(tester, 'player_next_episode_button').onPressed,
      isNull,
    );

    await tester.tap(prevEpisode);
    await tester.pumpAndSettle();

    expect(router.state.uri.path, '/watch/4');
  });

  testWidgets('TC172: a movie shows no episode buttons', (tester) async {
    when(() => cubit.target).thenReturn(const MovieTarget(1));
    await pumpPage(
      tester,
      readyState.copyWith(
        navigation: const EpisodeNavigation(previousId: 4, nextId: 6),
      ),
    );

    expect(prevEpisode, findsNothing);
    expect(nextEpisode, findsNothing);
  });

  testWidgets('TC173: an episode without sources shows back and both '
      'enabled episode buttons', (tester) async {
    await pumpPage(
      tester,
      const PlayerState(
        status: PlayerNoSources(),
        navigation: EpisodeNavigation(previousId: 4, nextId: 6),
      ),
    );

    expect(find.byKey(const Key('player_back_button')), findsOneWidget);
    for (final key in [
      'player_prev_episode_button',
      'player_next_episode_button',
    ]) {
      expect(episodeButton(tester, key).onPressed, isNotNull);
    }
  });

  testWidgets('TC179: on an episode back opens the title page at the current '
      'season instead of popping', (tester) async {
    final router = await pumpBackRouter(
      tester,
      readyState.copyWith(
        navigation: const EpisodeNavigation(titleId: 5, seasonNumber: 0),
      ),
      playerLocation: '/watch/5',
    );
    expect(router.canPop(), isTrue);

    await tester.tap(find.byKey(const Key('player_back_button')));
    await tester.pump();
    await tester.pump();

    expect(router.state.uri.toString(), '/title/5?season=0');
  });

  testWidgets('TC180: on a movie back opens its title page', (tester) async {
    when(() => cubit.target).thenReturn(const MovieTarget(1));
    final router = await pumpBackRouter(
      tester,
      readyState,
      playerLocation: '/watch/movie/1',
    );

    await tester.tap(find.byKey(const Key('player_back_button')));
    await tester.pump();
    await tester.pump();

    expect(router.state.uri.toString(), '/title/1');
  });

  testWidgets('TC181: an episode with unknown title goes back home while '
      'loading and after a failure', (tester) async {
    for (final state in const [
      PlayerState(),
      PlayerState(status: PlayerFailed(PlayerUnknownFailure())),
    ]) {
      final router = await pumpBackRouter(
        tester,
        state,
        playerLocation: '/watch/5',
      );

      await tester.tap(find.byKey(const Key('player_back_button')));
      await tester.pump();
      await tester.pump();

      expect(router.state.uri.toString(), AppRoutes.home);
    }
  });

  testWidgets('TC190: the video surface keeps one element through failed, '
      'loading and ready, so retry never detaches the video', (tester) async {
    final updates = StreamController<PlayerState>();
    addTearDown(updates.close);
    await pumpPage(tester, readyState, updates: updates.stream);
    final surface = find.byType(PlayerSurface);
    final element = tester.element(surface);

    for (final state in [
      const PlayerState(status: PlayerFailed(PlayerPlaybackFailure())),
      const PlayerState(),
      readyState,
    ]) {
      updates.add(state);
      await tester.pump();

      expect(surface, findsOneWidget);
      expect(tester.element(surface), same(element));
    }
  });

  testWidgets('TC191: on a phone the resume banner stays clear of the back '
      'button', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 780)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpPage(
      tester,
      readyState.copyWith(resumeOffer: const Duration(minutes: 45)),
    );

    final banner = tester.getRect(
      find.byKey(const Key('player_resume_banner')),
    );
    final back = tester.getRect(find.byKey(const Key('player_back_button')));

    expect(banner.overlaps(back), isFalse);
  });

  testWidgets('TC207: the episodes button opens the picker without touching '
      'playback, is disabled without a title and absent on a movie and while '
      'loading', (tester) async {
    const navigation = EpisodeNavigation(titleId: 7, seasonNumber: 2);
    final button = find.byKey(const Key('player_episodes_button'));
    for (final state in [
      readyState,
      const PlayerState(status: PlayerNoSources()),
      const PlayerState(status: PlayerFailed(PlayerUnknownFailure())),
    ]) {
      await pumpPage(tester, state);

      expect(tester.widget<IconButton>(button).onPressed, isNull);

      await pumpPage(tester, state.copyWith(navigation: navigation));
      await tester.tap(button, kind: PointerDeviceKind.mouse);
      await tester.pump(kDoubleTapTimeout);

      verify(() => picker.open(titleId: 7, seasonNumber: 2)).called(1);
    }
    verifyNever(() => cubit.togglePlay());
    verifyNever(() => cubit.seek(any()));
    verifyNever(() => cubit.seekBackward());
    verifyNever(() => cubit.seekForward());
    verifyNever(() => cubit.toggleFullscreen());

    await pumpPage(tester, const PlayerState(navigation: navigation));

    expect(button, findsNothing);

    when(() => cubit.target).thenReturn(const MovieTarget(1));
    await pumpPage(tester, readyState.copyWith(navigation: navigation));

    expect(button, findsNothing);
  });

  testWidgets('TC212: the picker shows loading, failure with retry and empty '
      'states, a tap outside only dismisses it', (tester) async {
    Future<void> pumpPicker(EpisodePickerState state) {
      whenListen(
        picker,
        const Stream<EpisodePickerState>.empty(),
        initialState: state,
      );
      return pumpPage(tester, playingState);
    }

    await pumpPicker(const EpisodePickerState(isOpen: true));

    expect(find.byKey(const Key('episode_picker_loading')), findsOneWidget);

    await pumpPicker(
      const EpisodePickerState(
        isOpen: true,
        status: EpisodePickerStatus.failure,
        failure: TitleNetworkFailure(),
      ),
    );

    expect(find.text(AppStrings.offlineMessage), findsOneWidget);

    await tester.tap(find.text(AppStrings.retry));

    verify(() => picker.retry()).called(1);

    await pumpPicker(
      const EpisodePickerState(
        isOpen: true,
        status: EpisodePickerStatus.success,
      ),
    );

    expect(find.text(TitleStrings.noEpisodes), findsOneWidget);

    for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
      await tester.tapAt(besideCenterControls(tester), kind: kind);
      await tester.pump(kDoubleTapTimeout);

      verify(() => picker.dismiss()).called(1);
      expect(controlsShown(tester), isTrue);
    }
    verifyNever(() => cubit.togglePlay());
  });

  testWidgets('TC218: the buffering ring outlines the center play button', (
    tester,
  ) async {
    await pumpPage(tester, const PlayerState(status: PlayerReady()));

    expect(
      tester.getRect(find.byKey(const Key('player_buffering'))),
      tester.getRect(find.byKey(const Key('player_center_play_button'))),
    );
  });

  testWidgets('TC14: hiding the page saves the progress once', (tester) async {
    when(() => cubit.saveProgress()).thenAnswer((_) async {});
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    await pumpPage(tester, readyState);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();

    verify(() => cubit.saveProgress()).called(1);
  });
}
