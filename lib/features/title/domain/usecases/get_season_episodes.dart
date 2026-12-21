import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/repositories/episodes_repository.dart';

class GetSeasonEpisodes {
  const GetSeasonEpisodes({required this._repository});

  final EpisodesRepository _repository;

  Future<List<Episode>> call({
    required int titleId,
    required int seasonNumber,
  }) => _repository.getSeasonEpisodes(
    titleId: titleId,
    seasonNumber: seasonNumber,
  );
}
