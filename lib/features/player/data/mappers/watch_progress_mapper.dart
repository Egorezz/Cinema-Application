import 'package:cinema_app/features/player/domain/entities/watch_progress.dart';

class WatchProgressMapper {
  const WatchProgressMapper();

  WatchProgress progress(Map<String, dynamic> row) {
    final position = row['position_sec'];
    final duration = row['duration_sec'];
    final isFinished = row['is_finished'];
    if (position is! num || duration is! num || isFinished is! bool) {
      throw FormatException('Unexpected watch progress row: $row');
    }
    return WatchProgress(
      position: Duration(seconds: position.toInt()),
      duration: Duration(seconds: duration.toInt()),
      isFinished: isFinished,
    );
  }
}
