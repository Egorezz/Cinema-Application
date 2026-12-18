import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/domain/usecases/get_video_sources.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fake_player.dart';

void main() {
  final hls = VideoSource(
    id: 1,
    url: Uri.parse('https://cdn.example.com/a.m3u8'),
    format: VideoFormat.hls,
  );
  final mp4 = VideoSource(
    id: 2,
    url: Uri.parse('https://cdn.example.com/b.mp4'),
    format: VideoFormat.mp4,
  );
  const ready = PlayerState(status: PlayerReady());

  late FakeVideoSourceRepository repository;
  late FakePlaybackEngine engine;
  late FakeFullscreenService fullscreen;

  setUp(() {
    repository = FakeVideoSourceRepository(result: [hls, mp4]);
    engine = FakePlaybackEngine();
    fullscreen = FakeFullscreenService();
  });

  PlayerCubit build() => PlayerCubit(
    target: const EpisodeTarget(7),
    getVideoSources: GetVideoSources(repository: repository),
    engine: engine,
    fullscreen: fullscreen,
  );

  blocTest<PlayerCubit, PlayerState>(
    'TC4: load plays only the first source',
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => const [PlayerState(), ready],
    verify: (_) {
      expect(repository.requests, [const EpisodeTarget(7)]);
      expect(engine.loaded, [hls]);
      expect(engine.playCalls, 1);
    },
  );

  blocTest<PlayerCubit, PlayerState>(
    'TC5: empty sources show noSources',
    setUp: () => repository.result = const [],
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => const [PlayerState(), PlayerState(status: PlayerNoSources())],
    verify: (_) => expect(engine.loaded, isEmpty),
  );

  blocTest<PlayerCubit, PlayerState>(
    'TC5: a request failure shows failed and a retry recovers',
    setUp: () => repository.failure = const PlayerNetworkFailure(),
    build: build,
    act: (cubit) async {
      await cubit.load();
      repository.failure = null;
      await cubit.load();
    },
    expect: () => const [
      PlayerState(),
      PlayerState(status: PlayerFailed(PlayerNetworkFailure())),
      PlayerState(),
      ready,
    ],
  );

  blocTest<PlayerCubit, PlayerState>(
    'TC6: engine snapshots replace the playback state',
    build: build,
    act: (cubit) async {
      await cubit.load();
      engine.snapshotController
        ..add(
          const PlaybackSnapshot(
            isPlaying: true,
            position: Duration(seconds: 10),
            duration: Duration(seconds: 60),
            bufferedEnd: Duration(seconds: 25),
          ),
        )
        ..add(
          const PlaybackSnapshot(
            isPlaying: true,
            isBuffering: false,
            position: Duration(seconds: 10),
            duration: Duration(seconds: 60),
            bufferedEnd: Duration(seconds: 25),
          ),
        );
      await Future<void>.delayed(Duration.zero);
    },
    skip: 2,
    expect: () => const [
      PlayerState(
        status: PlayerReady(),
        playback: PlaybackSnapshot(
          isPlaying: true,
          position: Duration(seconds: 10),
          duration: Duration(seconds: 60),
          bufferedEnd: Duration(seconds: 25),
        ),
      ),
      PlayerState(
        status: PlayerReady(),
        playback: PlaybackSnapshot(
          isPlaying: true,
          isBuffering: false,
          position: Duration(seconds: 10),
          duration: Duration(seconds: 60),
          bufferedEnd: Duration(seconds: 25),
        ),
      ),
    ],
  );

  blocTest<PlayerCubit, PlayerState>(
    'TC7: a playback failure from the engine shows failed',
    build: build,
    act: (cubit) async {
      await cubit.load();
      engine.failureController.add(const PlayerPlaybackFailure());
      await Future<void>.delayed(Duration.zero);
    },
    skip: 2,
    expect: () => const [
      PlayerState(status: PlayerFailed(PlayerPlaybackFailure())),
    ],
  );

  blocTest<PlayerCubit, PlayerState>(
    'TC8: togglePlay plays when paused and pauses when playing',
    build: build,
    seed: () => ready,
    act: (cubit) async {
      await cubit.togglePlay();
      engine.snapshotController.add(const PlaybackSnapshot(isPlaying: true));
      await Future<void>.delayed(Duration.zero);
      await cubit.togglePlay();
    },
    verify: (_) {
      expect(engine.playCalls, 1);
      expect(engine.pauseCalls, 1);
    },
  );

  blocTest<PlayerCubit, PlayerState>(
    'TC9: seek is clamped to 0…duration',
    build: build,
    seed: () => const PlayerState(
      status: PlayerReady(),
      playback: PlaybackSnapshot(duration: Duration(seconds: 60)),
    ),
    act: (cubit) => cubit
      ..seek(const Duration(seconds: -5))
      ..seek(const Duration(seconds: 90))
      ..seek(const Duration(seconds: 20)),
    verify: (_) => expect(engine.seeks, const [
      Duration.zero,
      Duration(seconds: 60),
      Duration(seconds: 20),
    ]),
  );

  blocTest<PlayerCubit, PlayerState>(
    'TC9: seek does nothing while the duration is unknown',
    build: build,
    seed: () => ready,
    act: (cubit) => cubit.seek(const Duration(seconds: 20)),
    verify: (_) => expect(engine.seeks, isEmpty),
  );

  PlayerState readyAt(int seconds, {int duration = 60}) => PlayerState(
    status: const PlayerReady(),
    playback: PlaybackSnapshot(
      position: Duration(seconds: seconds),
      duration: Duration(seconds: duration),
    ),
  );

  for (final (position, forward, backward) in const [
    (55, 60, 45),
    (5, 15, 0),
    (20, 30, 10),
  ]) {
    blocTest<PlayerCubit, PlayerState>(
      'TC28: at ${position}s seekForward goes to ${forward}s and '
      'seekBackward to ${backward}s within 0…60',
      build: build,
      seed: () => readyAt(position),
      act: (cubit) => cubit
        ..seekForward()
        ..seekBackward(),
      verify: (_) => expect(engine.seeks, [
        Duration(seconds: forward),
        Duration(seconds: backward),
      ]),
    );
  }

  blocTest<PlayerCubit, PlayerState>(
    'TC29: seekForward and seekBackward do nothing while the duration is '
    'unknown',
    build: build,
    seed: () => readyAt(20, duration: 0),
    act: (cubit) => cubit
      ..seekForward()
      ..seekBackward(),
    verify: (_) => expect(engine.seeks, isEmpty),
  );

  blocTest<PlayerCubit, PlayerState>(
    'TC10: volume is clamped, a volume while muted unmutes, toggleMute flips',
    build: build,
    seed: () => ready,
    act: (cubit) async {
      cubit
        ..setVolume(1.5)
        ..setVolume(-1)
        ..toggleMute();
      engine.snapshotController.add(const PlaybackSnapshot(isMuted: true));
      await Future<void>.delayed(Duration.zero);
      cubit
        ..setVolume(0.4)
        ..toggleMute();
    },
    verify: (_) {
      expect(engine.volumes, const [1.0, 0.0, 0.4]);
      expect(engine.mutes, const [true, false, false]);
    },
  );

  test('TC10: close disposes the engine', () async {
    final cubit = build();

    await cubit.close();

    expect(engine.disposeCalls, 1);
  });

  blocTest<PlayerCubit, PlayerState>(
    'TC24: an unexpected engine error shows failed with retry instead of '
    'an endless spinner',
    setUp: () => engine.loadError = StateError('interop'),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => const [
      PlayerState(),
      PlayerState(status: PlayerFailed(PlayerUnknownFailure())),
    ],
    verify: (_) => expect(engine.playCalls, 0),
  );

  test('TC39: toggle enters document fullscreen when supported and native '
      'fullscreen is unavailable', () async {
    final cubit = build();

    await cubit.toggleFullscreen();

    expect(fullscreen.enterCalls, 1);
    expect(engine.nativeFullscreenCalls, 0);
    await cubit.close();
  });

  test('TC48: toggle exits fullscreen when already fullscreen', () async {
    fullscreen.isFullscreen = true;
    final cubit = build();

    await cubit.toggleFullscreen();

    expect(fullscreen.exitCalls, 1);
    expect(fullscreen.enterCalls, 0);
    fullscreen.isFullscreen = false;
    await cubit.close();
  });

  blocTest<PlayerCubit, PlayerState>(
    'TC40: browser fullscreen changes drive isFullscreen',
    build: build,
    act: (cubit) async {
      fullscreen.emit(fullscreen: true);
      await Future<void>.delayed(Duration.zero);
      fullscreen.emit(fullscreen: false);
    },
    expect: () => const [PlayerState(isFullscreen: true), PlayerState()],
  );

  test(
    'TC41: toggle opens native fullscreen when the engine supports it',
    () async {
      engine.canEnterNativeFullscreenResult = true;
      final cubit = build();

      await cubit.toggleFullscreen();

      expect(engine.nativeFullscreenCalls, 1);
      expect(fullscreen.enterCalls, 0);
      await cubit.close();
    },
  );

  test('TC161: starts in fullscreen when the document already is', () async {
    fullscreen.isFullscreen = true;
    final cubit = build();

    expect(cubit.state.isFullscreen, isTrue);
    await cubit.close();
  });

  test('TC42: close exits fullscreen and disposes the service', () async {
    fullscreen.isFullscreen = true;
    final cubit = build();

    await cubit.close();

    expect(fullscreen.exitCalls, 1);
    expect(fullscreen.disposeCalls, 1);
  });
}
