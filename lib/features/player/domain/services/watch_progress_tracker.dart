import 'dart:developer';

import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/usecases/save_watch_progress.dart';

class WatchProgressTracker {
  WatchProgressTracker({required this._target, required this._save});

  final SaveWatchProgress _save;
  PlayerTarget _target;
  bool _isAttached = false;
  Duration _lastPosition = Duration.zero;
  bool _wasFinished = false;
  bool _finishAttempted = false;
  bool _finishSent = false;
  Future<void> _pendingSave = Future<void>.value();

  Duration get lastPosition => _lastPosition;

  Future<void> get pendingSave => _pendingSave;

  void switchTo(PlayerTarget target) {
    detach();
    _target = target;
    _lastPosition = Duration.zero;
    _wasFinished = false;
    _finishAttempted = false;
    _finishSent = false;
  }

  void attach({bool? wasFinished}) {
    _wasFinished = wasFinished ?? _wasFinished;
    _isAttached = true;
  }

  void detach() => _isAttached = false;

  void track(PlaybackSnapshot snapshot) {
    if (_isAttached && snapshot.position > Duration.zero) {
      _lastPosition = snapshot.position;
    }
  }

  bool crossesFinish(PlaybackSnapshot snapshot) =>
      !_finishAttempted && _shouldMarkFinished(snapshot);

  void save(PlaybackSnapshot snapshot) {
    final positionSec = snapshot.position.inSeconds;
    final durationSec = snapshot.duration.inSeconds;
    if (!_isAttached || durationSec <= 0 || positionSec <= 0) return;
    final markFinished = _shouldMarkFinished(snapshot);
    if (markFinished) {
      _finishAttempted = true;
      _finishSent = true;
    }
    final target = _target;
    _pendingSave = _pendingSave.then(
      (_) => _send(
        target,
        positionSec: positionSec,
        durationSec: durationSec,
        markFinished: markFinished,
      ),
    );
  }

  bool _shouldMarkFinished(PlaybackSnapshot snapshot) {
    if (_finishSent || _wasFinished) return false;
    final positionSec = snapshot.position.inSeconds;
    final durationSec = snapshot.duration.inSeconds;
    return durationSec > 0 &&
        positionSec > 0 &&
        positionSec * 10 >= durationSec * 9;
  }

  Future<void> _send(
    PlayerTarget target, {
    required int positionSec,
    required int durationSec,
    required bool markFinished,
  }) async {
    try {
      await _save(
        target,
        positionSec: positionSec,
        durationSec: durationSec,
        markFinished: markFinished,
      );
    } on Object catch (error, stackTrace) {
      if (markFinished && target == _target) _finishSent = false;
      log(
        'watch progress save failed',
        name: 'player',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
