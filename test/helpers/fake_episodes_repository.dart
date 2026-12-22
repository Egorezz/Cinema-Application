import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/repositories/episodes_repository.dart';

class FakeEpisodesRepository implements EpisodesRepository {
  FakeEpisodesRepository({this.result = const []});

  List<Episode> result;
  TitleFailure? failure;
  TitleFailure? seasonFailure;
  final List<(int, int)> calls = [];
  final Map<int, List<Episode>> resultsBySeason = {};
  final Map<int, Future<void>> gatesBySeason = {};
  final Map<int, ({int titleId, int seasonNumber})> seasonsByEpisode = {};

  @override
  Future<List<Episode>> getSeasonEpisodes({
    required int titleId,
    required int seasonNumber,
  }) async {
    calls.add((titleId, seasonNumber));
    final gate = gatesBySeason[seasonNumber];
    if (gate != null) await gate;
    final error = failure;
    if (error != null) throw error;
    return resultsBySeason[seasonNumber] ?? result;
  }

  @override
  Future<({int titleId, int seasonNumber})?> getEpisodeSeason(
    int episodeId,
  ) async {
    final error = seasonFailure;
    if (error != null) throw error;
    return seasonsByEpisode[episodeId];
  }
}
