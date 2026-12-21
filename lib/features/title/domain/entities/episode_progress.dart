import 'package:equatable/equatable.dart';

class EpisodeProgress extends Equatable {
  const EpisodeProgress({
    required this.positionSec,
    required this.durationSec,
    required this.isFinished,
  });

  final int positionSec;
  final int durationSec;
  final bool isFinished;

  double get fraction =>
      durationSec <= 0 ? 0.0 : (positionSec / durationSec).clamp(0.0, 1.0);

  @override
  List<Object?> get props => [positionSec, durationSec, isFinished];
}
