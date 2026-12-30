import 'dart:math';

typedef TimeRange = ({double start, double end});

class BufferedRanges {
  const BufferedRanges(this._ranges);

  static const double _maxJumpSeconds = 3;
  static const double _exitMarginSeconds = 0.05;
  static const double _minLoadedSeconds = 0.1;

  final List<TimeRange> _ranges;

  double? gapExit(double target, {required TimeRange segment}) {
    if (!_isLoaded(segment) || _contains(target)) return null;
    for (final range in _ranges) {
      if (range.start <= target) continue;
      final exit = min(
        range.start + _exitMarginSeconds,
        (range.start + range.end) / 2,
      );
      return exit - target <= _maxJumpSeconds ? exit : null;
    }
    return null;
  }

  bool _contains(double target) =>
      _ranges.any((range) => range.start <= target && target < range.end);

  bool _isLoaded(TimeRange segment) => _ranges.any(
    (range) =>
        min(range.end, segment.end) - max(range.start, segment.start) >
        _minLoadedSeconds,
  );
}
