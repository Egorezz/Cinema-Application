import 'package:equatable/equatable.dart';

enum SeekPreviewFrame { loading, ready, unavailable }

class SeekPreviewState extends Equatable {
  const SeekPreviewState({
    this.position,
    this.frame = SeekPreviewFrame.loading,
  });

  final Duration? position;
  final SeekPreviewFrame frame;

  bool get isVisible => position != null;

  @override
  List<Object?> get props => [position, frame];
}
