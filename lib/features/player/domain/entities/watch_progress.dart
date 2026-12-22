import 'package:equatable/equatable.dart';

class WatchProgress extends Equatable {
  const WatchProgress({
    required this.position,
    required this.duration,
    required this.isFinished,
  });

  final Duration position;
  final Duration duration;
  final bool isFinished;

  @override
  List<Object?> get props => [position, duration, isFinished];
}
