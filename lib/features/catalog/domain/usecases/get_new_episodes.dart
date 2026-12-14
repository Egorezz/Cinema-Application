import 'package:cinema_app/features/catalog/domain/entities/new_episode.dart';
import 'package:cinema_app/features/catalog/domain/repositories/home_repository.dart';

class GetNewEpisodes {
  const GetNewEpisodes({required this._repository});

  final HomeRepository _repository;

  Future<List<NewEpisode>> call() => _repository.newEpisodes();
}
