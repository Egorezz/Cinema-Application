import 'dart:async';

import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/entities/watch_progress.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/domain/repositories/episode_navigation_repository.dart';
import 'package:cinema_app/features/player/domain/repositories/video_source_repository.dart';
import 'package:cinema_app/features/player/domain/repositories/watch_progress_repository.dart';
import 'package:cinema_app/features/player/domain/services/frame_preview_engine.dart';
import 'package:cinema_app/features/player/domain/services/fullscreen_service.dart';
import 'package:cinema_app/features/player/domain/services/playback_engine.dart';

class FakeVideoSourceRepository implements VideoSourceRepository {
  FakeVideoSourceRepository({this.result = const [], this.failure});

  List<VideoSource> result;
  PlayerFailure? failure;
  final List<PlayerTarget> requests = [];
  final Map<PlayerTarget, List<VideoSource>> resultsByTarget = {};
  final Map<PlayerTarget, Future<void>> gates = {};

  @override
  Future<List<VideoSource>> sources(PlayerTarget target) async {
    requests.add(target);
    final gate = gates[target];
    if (gate != null) await gate;
    final error = failure;
    if (error != null) throw error;
    return resultsByTarget[target] ?? result;
  }
}

class FakeEpisodeNavigationRepository implements EpisodeNavigationRepository {
  PlayerFailure? failure;
  final List<int> requests = [];
  final Map<int, ({int? previousId, int? nextId})> resultsById = {};
  final Map<int, Future<void>> gates = {};

  @override
  Future<({int? previousId, int? nextId})> neighbours(int episodeId) async {
    requests.add(episodeId);
    final gate = gates[episodeId];
    if (gate != null) await gate;
    final error = failure;
    if (error != null) throw error;
    return resultsById[episodeId] ?? (previousId: null, nextId: null);
  }
}

typedef SavedProgress = ({
  PlayerTarget target,
  int positionSec,
  int durationSec,
  bool markFinished,
});

class FakeWatchProgressRepository implements WatchProgressRepository {
  FakeWatchProgressRepository({this.result, this.failure});

  WatchProgress? result;
  PlayerFailure? failure;
  Exception? saveError;
  Future<void>? saveGate;
  void Function(SavedProgress saved)? onSave;
  final List<SavedProgress> saves = [];
  final List<SavedProgress> completed = [];

  @override
  Future<WatchProgress?> progress(PlayerTarget target) async {
    final error = failure;
    if (error != null) throw error;
    return result;
  }

  @override
  Future<void> save(
    PlayerTarget target, {
    required int positionSec,
    required int durationSec,
    required bool markFinished,
  }) async {
    final saved = (
      target: target,
      positionSec: positionSec,
      durationSec: durationSec,
      markFinished: markFinished,
    );
    saves.add(saved);
    onSave?.call(saved);
    final gate = saveGate;
    saveGate = null;
    if (gate != null) await gate;
    final error = saveError;
    if (error != null) throw error;
    completed.add(saved);
  }
}

class FakePlaybackEngine implements PlaybackEngine {
  final snapshotController = StreamController<PlaybackSnapshot>.broadcast();
  final failureController = StreamController<PlayerPlaybackFailure>.broadcast();

  final List<VideoSource> loaded = [];
  final List<Duration> seeks = [];
  final List<double> volumes = [];
  final List<bool> mutes = [];
  Error? loadError;
  Future<void>? loadGate;
  bool canControlVolumeResult = true;
  bool canEnterNativeFullscreenResult = false;
  int nativeFullscreenCalls = 0;
  int playCalls = 0;
  int pauseCalls = 0;
  int disposeCalls = 0;

  @override
  String get viewType => 'fake-player';

  @override
  Object get viewParams => 'fake-player-0';

  @override
  bool get canControlVolume => canControlVolumeResult;

  @override
  bool get canEnterNativeFullscreen => canEnterNativeFullscreenResult;

  @override
  Stream<PlaybackSnapshot> get snapshots => snapshotController.stream;

  @override
  Stream<PlayerPlaybackFailure> get failures => failureController.stream;

  @override
  Future<void> load(VideoSource source) async {
    loaded.add(source);
    final gate = loadGate;
    if (gate != null) await gate;
    final error = loadError;
    if (error != null) throw error;
  }

  @override
  Future<void> play() async => playCalls++;

  @override
  void pause() => pauseCalls++;

  @override
  void seek(Duration position) => seeks.add(position);

  @override
  void setVolume(double volume) => volumes.add(volume);

  @override
  void setMuted({required bool muted}) => mutes.add(muted);

  @override
  void enterNativeFullscreen() => nativeFullscreenCalls++;

  @override
  Future<void> dispose() async {
    disposeCalls++;
    await Future.wait([snapshotController.close(), failureController.close()]);
  }
}

class FakeFramePreviewEngine implements FramePreviewEngine {
  final List<VideoSource> opened = [];
  final List<({Duration position, Completer<Duration?> result})> requests = [];
  final _progress = StreamController<void>.broadcast(sync: true);
  int releaseCalls = 0;
  int disposeCalls = 0;

  void reportProgress() => _progress.add(null);

  @override
  bool isSupported = true;

  @override
  Stream<void> get progress => _progress.stream;

  @override
  String get viewType => 'fake-seek-preview';

  @override
  Object get viewParams => 'fake-seek-preview-0';

  @override
  void open(VideoSource source) => opened.add(source);

  @override
  Future<Duration?> showFrame(Duration position) {
    final result = Completer<Duration?>();
    requests.add((position: position, result: result));
    return result.future;
  }

  @override
  void release() => releaseCalls++;

  @override
  Future<void> dispose() async {
    disposeCalls++;
    await _progress.close();
  }
}

class FakeFullscreenService implements FullscreenService {
  final _changes = StreamController<bool>.broadcast();

  @override
  bool isSupported = true;

  @override
  bool isFullscreen = false;

  int enterCalls = 0;
  int exitCalls = 0;
  int disposeCalls = 0;

  void emit({required bool fullscreen}) {
    isFullscreen = fullscreen;
    _changes.add(fullscreen);
  }

  @override
  Stream<bool> get changes => _changes.stream;

  @override
  Future<void> enter() async => enterCalls++;

  @override
  Future<void> exit() async => exitCalls++;

  @override
  Future<void> dispose() async {
    disposeCalls++;
    await _changes.close();
  }
}
