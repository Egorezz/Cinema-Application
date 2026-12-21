import 'dart:async';

import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/domain/repositories/episode_navigation_repository.dart';
import 'package:cinema_app/features/player/domain/repositories/video_source_repository.dart';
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
  FakeEpisodeNavigationRepository({this.result = EpisodeNavigation.none});

  EpisodeNavigation result;
  PlayerFailure? failure;
  final List<int> requests = [];
  final Map<int, EpisodeNavigation> resultsById = {};
  final Map<int, Future<void>> gates = {};

  @override
  Future<EpisodeNavigation> navigation(int episodeId) async {
    requests.add(episodeId);
    final gate = gates[episodeId];
    if (gate != null) await gate;
    final error = failure;
    if (error != null) throw error;
    return resultsById[episodeId] ?? result;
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
