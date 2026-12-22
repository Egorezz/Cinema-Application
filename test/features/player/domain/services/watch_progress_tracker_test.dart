import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/services/watch_progress_tracker.dart';
import 'package:cinema_app/features/player/domain/usecases/save_watch_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_player.dart';

void main() {
  late FakeWatchProgressRepository repository;
  late WatchProgressTracker tracker;

  PlaybackSnapshot at(int second) => PlaybackSnapshot(
    position: Duration(seconds: second),
    duration: const Duration(seconds: 600),
  );

  setUp(() {
    repository = FakeWatchProgressRepository();
    tracker = WatchProgressTracker(
      target: const EpisodeTarget(7),
      save: SaveWatchProgress(repository: repository),
    );
  });

  test('TC197: only an attached target is tracked and saved, switching '
      'the target forgets the position', () async {
    tracker
      ..track(at(60))
      ..save(at(60));
    await tracker.pendingSave;

    expect(tracker.lastPosition, Duration.zero);
    expect(repository.saves, isEmpty);

    tracker
      ..attach()
      ..track(at(60))
      ..save(at(60));

    expect(tracker.lastPosition, const Duration(minutes: 1));

    tracker
      ..switchTo(const EpisodeTarget(8))
      ..track(at(61))
      ..save(at(61));
    await tracker.pendingSave;

    expect(tracker.lastPosition, Duration.zero);
    expect(repository.saves.single.target, const EpisodeTarget(7));
  });

  test('TC198: the finish is crossed from exactly 90 % and only until the '
      'first attempt; a finished target never crosses it', () {
    tracker.attach();

    expect(tracker.crossesFinish(at(539)), isFalse);
    expect(tracker.crossesFinish(at(540)), isTrue);

    tracker.save(at(540));

    expect(tracker.crossesFinish(at(541)), isFalse);

    tracker
      ..switchTo(const EpisodeTarget(8))
      ..attach(wasFinished: true);

    expect(tracker.crossesFinish(at(540)), isFalse);

    tracker
      ..detach()
      ..attach();

    expect(tracker.crossesFinish(at(540)), isFalse);
  });
}
