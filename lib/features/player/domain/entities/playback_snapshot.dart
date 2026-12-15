import 'package:equatable/equatable.dart';

class PlaybackSnapshot extends Equatable {
  const PlaybackSnapshot({
    this.isPlaying = false,
    this.isBuffering = true,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.bufferedEnd = Duration.zero,
    this.volume = 1,
    this.isMuted = false,
  });

  final bool isPlaying;
  final bool isBuffering;
  final Duration position;
  final Duration duration;
  final Duration bufferedEnd;
  final double volume;
  final bool isMuted;

  PlaybackSnapshot copyWith({
    bool? isPlaying,
    bool? isBuffering,
    Duration? position,
    Duration? duration,
    Duration? bufferedEnd,
    double? volume,
    bool? isMuted,
  }) => PlaybackSnapshot(
    isPlaying: isPlaying ?? this.isPlaying,
    isBuffering: isBuffering ?? this.isBuffering,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    bufferedEnd: bufferedEnd ?? this.bufferedEnd,
    volume: volume ?? this.volume,
    isMuted: isMuted ?? this.isMuted,
  );

  @override
  List<Object?> get props => [
    isPlaying,
    isBuffering,
    position,
    duration,
    bufferedEnd,
    volume,
    isMuted,
  ];
}
