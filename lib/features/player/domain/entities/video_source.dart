import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:equatable/equatable.dart';

class VideoSource extends Equatable {
  const VideoSource({
    required this.id,
    required this.url,
    required this.format,
  });

  final int id;
  final Uri url;
  final VideoFormat format;

  @override
  List<Object?> get props => [id, url, format];
}
