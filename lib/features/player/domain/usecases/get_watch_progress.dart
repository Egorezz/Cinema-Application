import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/watch_progress.dart';
import 'package:cinema_app/features/player/domain/repositories/watch_progress_repository.dart';

class GetWatchProgress {
  const GetWatchProgress({required this._repository});

  final WatchProgressRepository _repository;

  Future<WatchProgress?> call(PlayerTarget target) =>
      _repository.progress(target);
}
