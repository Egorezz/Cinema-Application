import 'dart:async';

import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/entities/watch_progress.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/domain/usecases/get_episode_navigation.dart';
import 'package:cinema_app/features/player/domain/usecases/get_video_sources.dart';
import 'package:cinema_app/features/player/domain/usecases/get_watch_progress.dart';
import 'package:cinema_app/features/player/domain/usecases/save_watch_progress.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_state.dart';
import 'package:cinema_app/features/title/domain/usecases/get_episode_season.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fake_episodes_repository.dart';
import '../../../../../helpers/fake_player.dart';

void main() {
  const episode = EpisodeTarget(7);
  const tick = PlayerCubit.saveInterval;

  late FakeVideoSourceRepository sources;
  late FakeEpisodeNavigationRepository navigation;
  late FakeWatchProgressRepository progress;
  late FakePlaybackEngine engine;
  late FakeFullscreenService fullscreen;

  VideoSource sourceOf(int id) => VideoSource(
    id: id,
    url: Uri.parse('https://cdn.example.com/$id.m3u8'),
    format: VideoFormat.hls,
  );

  setUp(() {
    sources = FakeVideoSourceRepository(result: [sourceOf(7)]);
    navigation = FakeEpisodeNavigationRepository();
    progress = FakeWatchProgressRepository();
    engine = FakePlaybackEngine();
    fullscreen = FakeFullscreenService();
  });

  PlayerCubit build([PlayerTarget target = episode]) => PlayerCubit(
    target: target,
    getVideoSources: GetVideoSources(repository: sources),
    getEpisodeNavigation: GetEpisodeNavigation(
      repository: navigation,
      getEpisodeSeason: GetEpisodeSeason(repository: FakeEpisodesRepository()),
    ),
    getWatchProgress: GetWatchProgress(repository: progress),
    saveWatchProgress: SaveWatchProgress(repository: progress),
    engine: engine,
    fullscreen: fullscreen,
  );

  PlaybackSnapshot at(int second, {bool playing = true, int duration = 600}) =>
      PlaybackSnapshot(
        isPlaying: playing,
        isBuffering: false,
        position: Duration(seconds: second),
        duration: Duration(seconds: duration),
      );

  SavedProgress saved(
    int positionSec, {
    PlayerTarget target = episode,
    int durationSec = 600,
    bool markFinished = false,
  }) => (
    target: target,
    positionSec: positionSec,
    durationSec: durationSec,
    markFinished: markFinished,
  );

  PlayerCubit loaded(FakeAsync async) {
    final cubit = build();
    unawaited(cubit.load());
    async.flushMicrotasks();
    return cubit;
  }

  void push(FakeAsync async, PlaybackSnapshot snapshot) {
    engine.snapshotController.add(snapshot);
    async.flushMicrotasks();
  }

  void finish(FakeAsync async, PlayerCubit cubit) {
    unawaited(cubit.close());
    async.flushMicrotasks();
  }

  test('TC4: a 15 s tick saves while playing, nothing while paused', () {
    fakeAsync((async) {
      final cubit = loaded(async);
      push(async, at(20));

      async.elapse(tick);

      expect(progress.saves, [saved(20)]);
      finish(async, cubit);
    });

    progress.saves.clear();
    fakeAsync((async) {
      final cubit = loaded(async);
      push(async, at(20, playing: false));

      async.elapse(tick);

      expect(progress.saves, isEmpty);
      finish(async, cubit);
    });
  });

  test('TC5: a pause saves the current position', () {
    fakeAsync((async) {
      final cubit = loaded(async);
      push(async, at(30));

      push(async, at(31, playing: false));

      expect(progress.saves, [saved(31)]);
      finish(async, cubit);
    });
  });

  test('TC6: saveProgress saves, unless duration or position is zero', () {
    fakeAsync((async) {
      final cubit = loaded(async);
      push(async, at(40, playing: false));

      unawaited(cubit.saveProgress());
      async.flushMicrotasks();

      expect(progress.saves, [saved(40)]);

      push(async, at(40, playing: false, duration: 0));
      unawaited(cubit.saveProgress());
      push(async, at(0, playing: false));
      unawaited(cubit.saveProgress());
      async.flushMicrotasks();

      expect(progress.saves, [saved(40)]);
      finish(async, cubit);
    });
  });

  test('TC7: crossing 90 % saves at once with markFinished, later ticks '
      'never mark again; an already finished target is never marked', () {
    fakeAsync((async) {
      final cubit = loaded(async);
      push(async, at(500));

      push(async, at(540));

      expect(progress.saves, [saved(540, markFinished: true)]);

      push(async, at(545));
      async.elapse(tick);

      expect(progress.saves.last, saved(545));
      expect(progress.saves.where((save) => save.markFinished), hasLength(1));
      finish(async, cubit);
    });

    progress
      ..saves.clear()
      ..result = const WatchProgress(
        position: Duration(seconds: 590),
        duration: Duration(seconds: 600),
        isFinished: true,
      );
    fakeAsync((async) {
      final cubit = loaded(async);
      push(async, at(550));
      async.elapse(tick);

      expect(progress.saves, [saved(550)]);
      finish(async, cubit);
    });
  });

  test('TC8: open saves the old target before the new one loads; close '
      'saves before the engine is disposed', () async {
    final loadedAtSave = <int>[];
    final disposedAtSave = <int>[];
    progress.onSave = (_) {
      loadedAtSave.add(engine.loaded.length);
      disposedAtSave.add(engine.disposeCalls);
    };
    sources.resultsByTarget[const EpisodeTarget(8)] = [sourceOf(8)];
    final cubit = build();
    await cubit.load();
    engine.snapshotController.add(at(60));
    await Future<void>.delayed(Duration.zero);

    await cubit.open(const EpisodeTarget(8));

    expect(progress.saves, [saved(60)]);
    expect(loadedAtSave, [1]);
    expect(engine.loaded.last, sourceOf(8));

    engine.snapshotController.add(at(90));
    await Future<void>.delayed(Duration.zero);
    await cubit.close();

    expect(progress.saves.last, saved(90, target: const EpisodeTarget(8)));
    expect(disposedAtSave.last, 0);
    expect(engine.disposeCalls, 1);
  });

  test(
    'TC9: an unfinished saved position becomes the resume offer and '
    'playback starts from 0; finished, none or a failed fetch → no offer',
    () {
      const stored = WatchProgress(
        position: Duration(minutes: 45),
        duration: Duration(minutes: 90),
        isFinished: false,
      );
      fakeAsync((async) {
        progress.result = stored;
        final cubit = loaded(async);

        expect(cubit.state.resumeOffer, const Duration(minutes: 45));
        expect(cubit.state.status, const PlayerReady());
        push(async, at(0, duration: 5400));
        expect(engine.seeks, isEmpty);
        finish(async, cubit);
      });

      final noOffer = <String, void Function()>{
        'finished': () => progress.result = const WatchProgress(
          position: Duration(minutes: 45),
          duration: Duration(minutes: 90),
          isFinished: true,
        ),
        'none': () => progress.result = null,
        'fetch error': () => progress
          ..result = stored
          ..failure = const PlayerNetworkFailure(),
      };
      for (final MapEntry(key: name, value: arrange) in noOffer.entries) {
        fakeAsync((async) {
          engine = FakePlaybackEngine();
          arrange();
          final cubit = loaded(async);

          expect(cubit.state.resumeOffer, isNull, reason: name);
          expect(cubit.state.status, const PlayerReady(), reason: name);
          finish(async, cubit);
        });
      }
    },
  );

  test('TC10: the offer protects the stored position until accepted, '
      'dismissed, a user seek or 30 s from the start', () {
    progress.result = const WatchProgress(
      position: Duration(minutes: 45),
      duration: Duration(minutes: 90),
      isFinished: false,
    );
    fakeAsync((async) {
      final cubit = loaded(async);
      push(async, at(10, duration: 5400));
      async.elapse(tick);
      push(async, at(11, playing: false, duration: 5400));
      unawaited(cubit.saveProgress());
      async.flushMicrotasks();

      expect(progress.saves, isEmpty);

      cubit.acceptResume();

      expect(engine.seeks, [const Duration(minutes: 45)]);
      expect(cubit.state.resumeOffer, isNull);

      unawaited(cubit.load());
      async.flushMicrotasks();
      expect(cubit.state.resumeOffer, isNotNull);
      cubit.dismissResume();

      expect(cubit.state.resumeOffer, isNull);

      unawaited(cubit.load());
      async.flushMicrotasks();
      cubit.seekForward();

      expect(cubit.state.resumeOffer, isNull);

      unawaited(cubit.load());
      async.flushMicrotasks();
      push(async, at(30, duration: 5400));

      expect(cubit.state.resumeOffer, isNull);

      async.elapse(tick);

      expect(progress.saves, [saved(30, durationSec: 5400)]);
      finish(async, cubit);
    });
  });

  test('TC11: retry after a playback failure restarts from the last '
      'position without an offer', () {
    progress.result = const WatchProgress(
      position: Duration(seconds: 45),
      duration: Duration(seconds: 600),
      isFinished: false,
    );
    fakeAsync((async) {
      final cubit = loaded(async)..dismissResume();
      push(async, at(180));
      engine.failureController.add(const PlayerPlaybackFailure());
      async.flushMicrotasks();
      expect(cubit.state.status, isA<PlayerFailed>());

      unawaited(cubit.load());
      async.flushMicrotasks();
      push(async, const PlaybackSnapshot());
      push(async, at(0));

      expect(engine.seeks, [const Duration(minutes: 3)]);
      expect(cubit.state.resumeOffer, isNull);
      expect(cubit.state.status, const PlayerReady());
      finish(async, cubit);
    });
  });

  test('TC12: a failed save keeps playback, saves run one at a time in '
      'call order', () {
    fakeAsync((async) {
      final cubit = loaded(async);
      push(async, at(40, playing: false));
      final before = cubit.state;
      progress.saveError = Exception('offline');

      unawaited(cubit.saveProgress());
      async.flushMicrotasks();

      expect(cubit.state, before);
      expect(progress.completed, isEmpty);

      progress.saveError = null;
      final gate = Completer<void>();
      progress.saveGate = gate.future;
      unawaited(cubit.saveProgress());
      push(async, at(50, playing: false));
      unawaited(cubit.saveProgress());
      async.flushMicrotasks();

      expect(progress.saves, hasLength(2));

      gate.complete();
      async.flushMicrotasks();

      expect(progress.completed, [saved(40), saved(50)]);
      finish(async, cubit);
    });
  });

  test('TC20: snapshots of the old video while the next episode loads are '
      'never saved for the next episode', () {
    fakeAsync((async) {
      const next = EpisodeTarget(8);
      final cubit = loaded(async);
      push(async, at(560));
      progress.saves.clear();
      final gate = Completer<void>();
      sources.gates[next] = gate.future;
      sources.resultsByTarget[next] = [sourceOf(8)];

      unawaited(cubit.open(next));
      async.flushMicrotasks();
      progress.saves.clear();
      push(async, at(570));
      async.elapse(tick);
      push(async, at(571, playing: false));

      expect(progress.saves, isEmpty);

      gate.complete();
      async.flushMicrotasks();
      push(async, at(20));
      async.elapse(tick);

      expect(progress.saves, [saved(20, target: next)]);
      finish(async, cubit);
    });
  });

  test('TC21: a ?t= start position seeks there and shows no offer even '
      'with stored progress', () {
    progress.result = const WatchProgress(
      position: Duration(minutes: 45),
      duration: Duration(minutes: 90),
      isFinished: false,
    );
    fakeAsync((async) {
      final cubit = build();
      unawaited(cubit.load(startAt: const Duration(minutes: 2)));
      async.flushMicrotasks();
      push(async, at(0, duration: 5400));

      expect(cubit.state.resumeOffer, isNull);
      expect(engine.seeks, [const Duration(minutes: 2)]);
      finish(async, cubit);
    });
  });

  test('TC192: accepting the offer before the duration is known seeks once '
      'the duration arrives', () {
    progress.result = const WatchProgress(
      position: Duration(minutes: 3),
      duration: Duration(minutes: 10),
      isFinished: false,
    );
    fakeAsync((async) {
      final cubit = loaded(async)..acceptResume();

      expect(cubit.state.resumeOffer, isNull);
      expect(engine.seeks, isEmpty);

      push(async, at(0));

      expect(engine.seeks, [const Duration(minutes: 3)]);
      finish(async, cubit);
    });
  });

  test('TC193: switching to an episode without sources stops the previous '
      'video', () {
    fakeAsync((async) {
      final cubit = loaded(async);
      push(async, at(100));
      sources.result = [];
      unawaited(cubit.open(const EpisodeTarget(8)));
      async.flushMicrotasks();

      expect(cubit.state.status, isA<PlayerNoSources>());
      expect(engine.pauseCalls, 1);
      finish(async, cubit);
    });
  });

  test('TC194: a failed finished save is retried on the next tick, not on '
      'every snapshot', () {
    fakeAsync((async) {
      final cubit = loaded(async);
      progress.saveError = Exception('offline');
      push(async, at(540));
      push(async, at(541));
      push(async, at(542));

      expect(progress.saves, [saved(540, markFinished: true)]);

      progress.saveError = null;
      async.elapse(tick);

      expect(progress.completed, [saved(542, markFinished: true)]);

      async.elapse(tick);

      expect(progress.completed.last, saved(542));
      finish(async, cubit);
    });
  });

  test('TC195: close tears the player down without waiting for a slow '
      'save', () async {
    final cubit = build();
    await cubit.load();
    engine.snapshotController.add(at(60));
    await pumpEventQueue();
    fullscreen.isFullscreen = true;
    final gate = Completer<void>();
    progress.saveGate = gate.future;

    final closing = cubit.close();
    await pumpEventQueue();

    expect(progress.saves, [saved(60)]);
    expect(fullscreen.exitCalls, 1);
    expect(engine.disposeCalls, 1);
    expect(progress.completed, isEmpty);

    gate.complete();
    await closing;

    expect(progress.completed, [saved(60)]);
  });

  test('TC196: retry before the first frame keeps the ?t= start, another '
      'episode does not inherit it', () {
    fakeAsync((async) {
      final cubit = build();
      sources.failure = const PlayerPlaybackFailure();
      unawaited(cubit.load(startAt: const Duration(minutes: 1)));
      async.flushMicrotasks();
      expect(cubit.state.status, isA<PlayerFailed>());

      sources.failure = null;
      unawaited(cubit.load());
      async.flushMicrotasks();
      push(async, at(0));

      expect(engine.seeks, [const Duration(minutes: 1)]);

      engine.failureController.add(const PlayerPlaybackFailure());
      async.flushMicrotasks();
      unawaited(cubit.open(const EpisodeTarget(8)));
      async.flushMicrotasks();
      push(async, const PlaybackSnapshot());
      push(async, at(0));

      expect(engine.seeks, hasLength(1));
      finish(async, cubit);
    });
  });
}
