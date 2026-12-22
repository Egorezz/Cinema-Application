import 'package:cinema_app/features/title/domain/repositories/episodes_repository.dart';

class GetEpisodeSeason {
  const GetEpisodeSeason({required this._repository});

  final EpisodesRepository _repository;

  Future<({int titleId, int seasonNumber})?> call(int episodeId) =>
      _repository.getEpisodeSeason(episodeId);
}
