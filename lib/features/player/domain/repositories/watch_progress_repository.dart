import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/watch_progress.dart';

abstract interface class WatchProgressRepository {
  Future<WatchProgress?> progress(PlayerTarget target);

  Future<void> save(
    PlayerTarget target, {
    required int positionSec,
    required int durationSec,
    required bool markFinished,
  });
}
