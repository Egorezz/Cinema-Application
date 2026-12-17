import 'package:cinema_app/features/player/domain/services/fullscreen_service.dart';

class PlatformFullscreenServiceImpl implements FullscreenService {
  PlatformFullscreenServiceImpl();

  @override
  bool get isSupported => false;

  @override
  bool get isFullscreen => false;

  @override
  Stream<bool> get changes => const Stream<bool>.empty();

  @override
  Future<void> enter() async {}

  @override
  Future<void> exit() async {}

  @override
  Future<void> dispose() async {}
}
