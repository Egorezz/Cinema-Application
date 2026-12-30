import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/services/frame_preview_engine.dart';

class PlatformFramePreviewEngineImpl implements FramePreviewEngine {
  PlatformFramePreviewEngineImpl();

  @override
  bool get isSupported => false;

  @override
  String get viewType => 'cinema-seek-preview-unsupported';

  @override
  Object get viewParams => viewType;

  @override
  Stream<void> get progress => const Stream.empty();

  @override
  void open(VideoSource source) {}

  @override
  Future<Duration?> showFrame(Duration position) async => null;

  @override
  void release() {}

  @override
  Future<void> dispose() async {}
}
