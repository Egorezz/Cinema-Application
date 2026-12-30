import 'package:cinema_app/features/player/domain/entities/video_source.dart';

abstract interface class FramePreviewEngine {
  bool get isSupported;

  String get viewType;

  Object get viewParams;

  Stream<void> get progress;

  void open(VideoSource source);

  Future<Duration?> showFrame(Duration position);

  void release();

  Future<void> dispose();
}
