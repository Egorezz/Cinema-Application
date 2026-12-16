import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';

abstract interface class VideoSourceRepository {
  Future<List<VideoSource>> sources(PlayerTarget target);
}
