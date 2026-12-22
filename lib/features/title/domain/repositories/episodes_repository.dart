import 'package:cinema_app/features/title/domain/entities/episode.dart';

abstract interface class EpisodesRepository {
  Future<List<Episode>> getSeasonEpisodes({
    required int titleId,
    required int seasonNumber,
  });

  Future<({int titleId, int seasonNumber})?> getEpisodeSeason(int episodeId);
}
