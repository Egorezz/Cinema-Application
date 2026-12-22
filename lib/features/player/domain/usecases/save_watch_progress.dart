import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/repositories/watch_progress_repository.dart';

class SaveWatchProgress {
  const SaveWatchProgress({required this._repository});

  final WatchProgressRepository _repository;

  Future<void> call(
    PlayerTarget target, {
    required int positionSec,
    required int durationSec,
    required bool markFinished,
  }) => _repository.save(
    target,
    positionSec: positionSec,
    durationSec: durationSec,
    markFinished: markFinished,
  );
}
