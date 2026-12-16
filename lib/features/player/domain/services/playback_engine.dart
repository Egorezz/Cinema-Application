import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';

abstract interface class PlaybackEngine {
  String get viewType;

  Object get viewParams;

  bool get canControlVolume;

  bool get canEnterNativeFullscreen;

  Stream<PlaybackSnapshot> get snapshots;

  Stream<PlayerPlaybackFailure> get failures;

  Future<void> load(VideoSource source);

  Future<void> play();

  void pause();

  void seek(Duration position);

  void setVolume(double volume);

  void setMuted({required bool muted});

  void enterNativeFullscreen();

  Future<void> dispose();
}
