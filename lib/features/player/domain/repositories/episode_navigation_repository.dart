import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';

abstract interface class EpisodeNavigationRepository {
  Future<EpisodeNavigation> navigation(int episodeId);
}
