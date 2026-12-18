abstract interface class FullscreenService {
  bool get isSupported;

  bool get isFullscreen;

  Stream<bool> get changes;

  Future<void> enter();

  Future<void> exit();

  Future<void> dispose();
}
