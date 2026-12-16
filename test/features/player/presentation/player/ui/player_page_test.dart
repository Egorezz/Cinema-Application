import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/player_page.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockPlayerCubit extends MockCubit<PlayerState> implements PlayerCubit;

void main() {
  const playback = PlaybackSnapshot(
    isBuffering: false,
    position: Duration(seconds: 65),
    duration: Duration(seconds: 3725),
    bufferedEnd: Duration(seconds: 100),
  );
  const readyState = PlayerState(status: PlayerReady(), playback: playback);

  late _MockPlayerCubit cubit;

  setUpAll(() => registerFallbackValue(Duration.zero));

  setUp(() {
    cubit = _MockPlayerCubit();
    when(() => cubit.viewType).thenReturn('fake-player');
    when(() => cubit.viewParams).thenReturn('fake-player-0');
    when(() => cubit.canControlVolume).thenReturn(true);
    when(() => cubit.canEnterNativeFullscreen).thenReturn(false);
    when(() => cubit.togglePlay()).thenAnswer((_) async {});
    when(() => cubit.load()).thenAnswer((_) async {});
  });

  Future<void> pumpPage(
    WidgetTester tester,
    PlayerState state, {
    Stream<PlayerState> updates = const Stream<PlayerState>.empty(),
  }) async {
    whenListen(cubit, updates, initialState: state);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: AppTheme.light(),
        home: BlocProvider<PlayerCubit>.value(
          value: cubit,
          child: const PlayerPage(),
        ),
      ),
    );
    await tester.pump();
  }

  final seekSlider = find.byKey(const Key('player_seek_slider'));
  final volumeSlider = find.byKey(const Key('player_volume_slider'));

  testWidgets('TC12: ready state shows time, seek and buffered values, play '
      'icon and the buffering indicator only while buffering', (tester) async {
    await pumpPage(tester, readyState);

    expect(find.text('1:05 / 1:02:05'), findsOneWidget);
    final slider = tester.widget<Slider>(seekSlider);
    expect(slider.value, 65);
    expect(slider.max, 3725);
    expect(slider.secondaryTrackValue, 100);
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.byKey(const Key('player_buffering')), findsNothing);

    await pumpPage(
      tester,
      readyState.copyWith(playback: playback.copyWith(isBuffering: true)),
    );

    expect(find.byKey(const Key('player_buffering')), findsOneWidget);
  });

  testWidgets('TC13: touch and mouse on play button and video area toggle '
      'play; mute button toggles mute', (tester) async {
    await pumpPage(tester, readyState);
    final playButton = find.byKey(const Key('player_play_button'));
    final videoArea = find.byKey(const Key('player_video_area'));

    for (final kind in const [
      PointerDeviceKind.touch,
      PointerDeviceKind.mouse,
    ]) {
      await tester.tap(playButton, kind: kind);
      await tester.tap(videoArea, kind: kind);
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('player_mute_button')));

    verify(() => cubit.togglePlay()).called(4);
    verify(() => cubit.toggleMute()).called(1);
  });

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

  testWidgets('TC26: the fullscreen button is shown only when native '
      'fullscreen is available and opens it', (tester) async {
    final fullscreenButton = find.byKey(const Key('player_fullscreen_button'));
    await pumpPage(tester, readyState);

    expect(fullscreenButton, findsNothing);

    when(() => cubit.canEnterNativeFullscreen).thenReturn(true);
    await pumpPage(tester, readyState);
    await tester.tap(fullscreenButton);

    verify(() => cubit.enterNativeFullscreen()).called(1);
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
}
