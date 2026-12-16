import 'dart:async';

import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:cinema_app/features/player/domain/services/playback_engine.dart';

class PlatformPlaybackEngineImpl implements PlaybackEngine {
  PlatformPlaybackEngineImpl();

  final _snapshots = StreamController<PlaybackSnapshot>.broadcast();
  final _failures = StreamController<PlayerPlaybackFailure>.broadcast();

  @override
  String get viewType => 'cinema-player-unsupported';

  @override
  Object get viewParams => viewType;

  @override
  bool get canControlVolume => false;

  @override
  bool get canEnterNativeFullscreen => false;

  @override
  Stream<PlaybackSnapshot> get snapshots => _snapshots.stream;

  @override
  Stream<PlayerPlaybackFailure> get failures => _failures.stream;

  @override
  Future<void> load(VideoSource source) async =>
      _failures.add(const PlayerPlaybackFailure());

  @override
  Future<void> play() async {}

  @override
  void pause() {}

  @override
  void seek(Duration position) {}

  @override
  void setVolume(double volume) {}

  @override
  void setMuted({required bool muted}) {}

  @override
  void enterNativeFullscreen() {}

  @override
  Future<void> dispose() async {
    await Future.wait([_snapshots.close(), _failures.close()]);
  }
}
