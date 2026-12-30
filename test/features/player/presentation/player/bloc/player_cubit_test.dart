import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/domain/usecases/get_episode_navigation.dart';
import 'package:cinema_app/features/player/domain/usecases/get_video_sources.dart';
import 'package:cinema_app/features/player/domain/usecases/get_watch_progress.dart';
import 'package:cinema_app/features/player/domain/usecases/save_watch_progress.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/title/domain/usecases/get_episode_season.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fake_episodes_repository.dart';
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
  final loaded = ready.copyWith(source: hls);

  late FakeVideoSourceRepository repository;
  late FakeEpisodeNavigationRepository navigation;
  late FakeEpisodesRepository episodes;
  late FakeWatchProgressRepository progress;
  late FakePlaybackEngine engine;
  late FakeFullscreenService fullscreen;

  setUp(() {
    repository = FakeVideoSourceRepository(result: [hls, mp4]);
    navigation = FakeEpisodeNavigationRepository();
    episodes = FakeEpisodesRepository();
    progress = FakeWatchProgressRepository();
    engine = FakePlaybackEngine();
    fullscreen = FakeFullscreenService();
  });

  PlayerCubit buildFor(PlayerTarget target) => PlayerCubit(
    target: target,
    getVideoSources: GetVideoSources(repository: repository),
    getEpisodeNavigation: GetEpisodeNavigation(
      repository: navigation,
      getEpisodeSeason: GetEpisodeSeason(repository: episodes),
    ),
    getWatchProgress: GetWatchProgress(repository: progress),
    saveWatchProgress: SaveWatchProgress(repository: progress),
    engine: engine,
    fullscreen: fullscreen,
  );

  PlayerCubit build() => buildFor(const EpisodeTarget(7));

  VideoSource sourceOf(int episodeId) => VideoSource(
    id: 100 + episodeId,
    url: Uri.parse('https://cdn.example.com/$episodeId.m3u8'),
    format: VideoFormat.hls,
  );

  void stubEpisode(int episodeId, EpisodeNavigation episodeNavigation) {
    repository.resultsByTarget[EpisodeTarget(episodeId)] = [
      sourceOf(episodeId),
    ];
    navigation.resultsById[episodeId] = (
      previousId: episodeNavigation.previousId,
      nextId: episodeNavigation.nextId,
    );
    if ((episodeNavigation.titleId, episodeNavigation.seasonNumber) case (
      final int titleId,
      final int seasonNumber,
    )) {
      episodes.seasonsByEpisode[episodeId] = (
        titleId: titleId,
        seasonNumber: seasonNumber,
      );
    }
  }

  test(
    'TC170: a stale open that finishes after a newer one is ignored',
    () async {
      stubEpisode(5, const EpisodeNavigation(previousId: 4, nextId: 6));
      stubEpisode(6, const EpisodeNavigation(previousId: 5, nextId: 7));
      stubEpisode(7, const EpisodeNavigation(previousId: 6, nextId: 8));
      final cubit = buildFor(const EpisodeTarget(5));
      addTearDown(cubit.close);
      await cubit.load();
      final staleGate = Completer<void>();
      repository.gates[const EpisodeTarget(6)] = staleGate.future;
      navigation.gates[6] = staleGate.future;

      final stale = cubit.open(const EpisodeTarget(6));
      await cubit.open(const EpisodeTarget(7));
      staleGate.complete();
      await stale;
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, const PlayerReady());
      expect(
        cubit.state.navigation,
        const EpisodeNavigation(previousId: 6, nextId: 8),
      );
      expect(engine.loaded.last, sourceOf(7));
    },
  );

  blocTest<PlayerCubit, PlayerState>(
    'TC4: load plays only the first source',
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [const PlayerState(), loaded],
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
    expect: () => [
      const PlayerState(),
      const PlayerState(status: PlayerFailed(PlayerNetworkFailure())),
      const PlayerState(),
      loaded,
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
    expect: () => [
      loaded.copyWith(
        playback: const PlaybackSnapshot(
          isPlaying: true,
          position: Duration(seconds: 10),
          duration: Duration(seconds: 60),
          bufferedEnd: Duration(seconds: 25),
        ),
      ),
      loaded.copyWith(
        playback: const PlaybackSnapshot(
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
    expect: () => [
      loaded.copyWith(status: const PlayerFailed(PlayerPlaybackFailure())),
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

  test('TC166: load on an episode ends ready with its neighbours', () async {
    stubEpisode(5, const EpisodeNavigation(previousId: 4, nextId: 6));
    final cubit = buildFor(const EpisodeTarget(5));
    addTearDown(cubit.close);

    await cubit.load();
    await Future<void>.delayed(Duration.zero);

    expect(
      cubit.state,
      ready.copyWith(
        source: sourceOf(5),
        navigation: const EpisodeNavigation(previousId: 4, nextId: 6),
      ),
    );
    expect(navigation.requests, [5]);
  });

  test('TC167: load on a movie never asks for neighbours', () async {
    final cubit = buildFor(const MovieTarget(1));
    addTearDown(cubit.close);

    await cubit.load();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, loaded);
    expect(navigation.requests, isEmpty);
  });

  test('TC168: a neighbours failure keeps playback ready without '
      'neighbours', () async {
    navigation.failure = const PlayerNetworkFailure();
    final cubit = buildFor(const EpisodeTarget(5));
    addTearDown(cubit.close);

    await cubit.load();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, loaded);
    expect(engine.playCalls, 1);
  });

  test('TC169: open switches the episode in place keeping fullscreen and '
      'the engine, the same target does nothing', () async {
    stubEpisode(5, const EpisodeNavigation(previousId: 4, nextId: 6));
    stubEpisode(6, const EpisodeNavigation(previousId: 5, nextId: 7));
    final cubit = buildFor(const EpisodeTarget(5));
    addTearDown(cubit.close);
    await cubit.load();
    await Future<void>.delayed(Duration.zero);
    final states = <PlayerState>[];
    final subscription = cubit.stream.listen(states.add);
    addTearDown(subscription.cancel);

    await cubit.open(const EpisodeTarget(6));
    await Future<void>.delayed(Duration.zero);

    expect(states.first, const PlayerState(status: PlayerReady()));
    expect(
      states.last,
      ready.copyWith(
        source: sourceOf(6),
        navigation: const EpisodeNavigation(previousId: 5, nextId: 7),
      ),
    );
    expect(cubit.target, const EpisodeTarget(6));
    expect(repository.requests.last, const EpisodeTarget(6));
    expect(engine.loaded.last, sourceOf(6));
    expect(fullscreen.exitCalls, 0);
    expect(engine.disposeCalls, 0);

    states.clear();
    await cubit.open(const EpisodeTarget(6));
    await Future<void>.delayed(Duration.zero);

    expect(states, isEmpty);
  });

  test('TC232: switching the episode clears the source until the new one is '
      'ready', () async {
    stubEpisode(5, EpisodeNavigation.none);
    stubEpisode(6, EpisodeNavigation.none);
    final cubit = buildFor(const EpisodeTarget(5));
    addTearDown(cubit.close);
    await cubit.load();
    final sources = <VideoSource?>[];
    final subscription = cubit.stream.listen(
      (state) => sources.add(state.source),
    );
    addTearDown(subscription.cancel);

    await cubit.open(const EpisodeTarget(6));
    await Future<void>.delayed(Duration.zero);

    expect(sources.first, isNull);
    expect(sources.last, sourceOf(6));
  });

  test('TC177: switching from a ready episode never emits PlayerLoading, '
      'so the video element stays in the document for play()', () async {
    stubEpisode(5, const EpisodeNavigation(previousId: 4, nextId: 6));
    stubEpisode(6, const EpisodeNavigation(previousId: 5, nextId: 7));
    final cubit = buildFor(const EpisodeTarget(5));
    addTearDown(cubit.close);
    await cubit.load();
    await Future<void>.delayed(Duration.zero);
    final states = <PlayerState>[];
    final subscription = cubit.stream.listen(states.add);
    addTearDown(subscription.cancel);

    await cubit.open(const EpisodeTarget(6));
    await Future<void>.delayed(Duration.zero);

    expect(states, isNotEmpty);
    expect(states.where((state) => state.status is PlayerLoading), isEmpty);
  });

  test('TC183: after open the navigation carries the new episode title and '
      'season', () async {
    stubEpisode(
      5,
      const EpisodeNavigation(titleId: 5, seasonNumber: 1, nextId: 6),
    );
    stubEpisode(
      6,
      const EpisodeNavigation(titleId: 5, seasonNumber: 2, previousId: 5),
    );
    final cubit = buildFor(const EpisodeTarget(5));
    addTearDown(cubit.close);
    await cubit.load();
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.navigation.seasonNumber, 1);

    await cubit.open(const EpisodeTarget(6));
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.navigation.titleId, 5);
    expect(cubit.state.navigation.seasonNumber, 2);
  });

  Future<void> emitDuration(int seconds) async {
    engine.snapshotController.add(
      PlaybackSnapshot(duration: Duration(seconds: seconds)),
    );
    await Future<void>.delayed(Duration.zero);
  }

  test('5.6-TC2: load with a start seeks once when the duration is '
      'known', () async {
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(startAt: const Duration(seconds: 120));
    await emitDuration(600);
    await emitDuration(600);

    expect(engine.seeks, [const Duration(seconds: 120)]);
  });

  test('5.6-TC3: a start beyond the duration does not seek', () async {
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(startAt: const Duration(seconds: 700));
    await emitDuration(600);

    expect(engine.seeks, isEmpty);
  });

  test('5.6-TC4: opening another target without a start drops the pending '
      'start', () async {
    stubEpisode(7, EpisodeNavigation.none);
    stubEpisode(8, EpisodeNavigation.none);
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(startAt: const Duration(seconds: 120));
    await cubit.open(const EpisodeTarget(8));
    await emitDuration(600);

    expect(engine.seeks, isEmpty);
  });

  test('5.6-TC4a: a duration that arrives while the engine is still loading '
      'applies the start', () async {
    final gate = Completer<void>();
    engine.loadGate = gate.future;
    final cubit = build();
    addTearDown(cubit.close);

    final loading = cubit.load(startAt: const Duration(seconds: 120));
    await Future<void>.delayed(Duration.zero);
    await emitDuration(600);
    gate.complete();
    await loading;

    expect(engine.seeks, [const Duration(seconds: 120)]);
  });

  test('5.6-TC4b: a start on open waits for the new source duration, not the '
      'stale one', () async {
    stubEpisode(7, EpisodeNavigation.none);
    stubEpisode(8, EpisodeNavigation.none);
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load();
    await emitDuration(600);

    await cubit.open(
      const EpisodeTarget(8),
      startAt: const Duration(seconds: 120),
    );
    await emitDuration(600);

    expect(engine.seeks, isEmpty);

    await emitDuration(0);
    await emitDuration(900);

    expect(engine.seeks, [const Duration(seconds: 120)]);
  });
}
