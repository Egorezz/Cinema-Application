import 'dart:developer';

import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/repositories/episode_navigation_repository.dart';
import 'package:cinema_app/features/title/domain/usecases/get_episode_season.dart';

class GetEpisodeNavigation {
  const GetEpisodeNavigation({
    required this._repository,
    required this._getEpisodeSeason,
  });

  final EpisodeNavigationRepository _repository;
  final GetEpisodeSeason _getEpisodeSeason;

  Future<EpisodeNavigation> call(int episodeId) async {
    final neighboursRequest = _repository.neighbours(episodeId);
    final seasonRequest = _seasonOrNull(episodeId);
    await Future.wait<Object?>([neighboursRequest, seasonRequest]);
    final neighbours = await neighboursRequest;
    final season = await seasonRequest;
    return EpisodeNavigation(
      titleId: season?.titleId,
      seasonNumber: season?.seasonNumber,
      previousId: neighbours.previousId,
      nextId: neighbours.nextId,
    );
  }

  Future<({int titleId, int seasonNumber})?> _seasonOrNull(
    int episodeId,
  ) async {
    try {
      return await _getEpisodeSeason(episodeId);
    } on Object catch (error, stackTrace) {
      log(
        'episode season failed',
        name: 'player',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }
}
