import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/repositories/video_source_repository.dart';

class GetVideoSources {
  const GetVideoSources({required this._repository});

  final VideoSourceRepository _repository;

  Future<List<VideoSource>> call(PlayerTarget target) =>
      _repository.sources(target);
}
