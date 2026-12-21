import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/repositories/episode_navigation_repository.dart';

class GetEpisodeNavigation {
  const GetEpisodeNavigation({required this._repository});

  final EpisodeNavigationRepository _repository;

  Future<EpisodeNavigation> call(int episodeId) =>
      _repository.navigation(episodeId);
}
