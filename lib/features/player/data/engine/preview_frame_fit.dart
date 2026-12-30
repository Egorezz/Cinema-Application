import 'dart:math';

enum PreviewFrameFit {
  contain,
  cover;

  static const double _boxAspectRatio = 16 / 9;
  static const double _maxCroppedShare = 0.15;

  static PreviewFrameFit fromVideoSize(int width, int height) {
    if (width <= 0 || height <= 0) return contain;
    final aspectRatio = width / height;
    final visibleShare =
        min(aspectRatio, _boxAspectRatio) / max(aspectRatio, _boxAspectRatio);
    return 1 - visibleShare <= _maxCroppedShare ? cover : contain;
  }
}
