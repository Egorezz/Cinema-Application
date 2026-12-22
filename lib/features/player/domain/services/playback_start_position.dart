class PlaybackStartPosition {
  Duration? _requested;
  Duration? _pending;
  bool _isNewSourceReady = false;

  Duration? get requested => _requested;

  void request(Duration? start, {required Duration currentDuration}) {
    _requested = start != null && start > Duration.zero ? start : null;
    _pending = _requested;
    _isNewSourceReady = currentDuration == Duration.zero;
  }

  void deferUntilDuration(Duration start) {
    _pending = start;
    _isNewSourceReady = true;
  }

  void cancelPending() => _pending = null;

  void clear() {
    _requested = null;
    _pending = null;
  }

  Duration? takeFor(Duration duration) {
    if (duration == Duration.zero) {
      _isNewSourceReady = true;
      return null;
    }
    final start = _pending;
    if (start == null || !_isNewSourceReady) return null;
    _pending = null;
    return start < duration ? start : null;
  }
}
