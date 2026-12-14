import 'package:cinema_app/features/catalog/domain/entities/catalog_genre.dart';
import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/new_episode.dart';
import 'package:cinema_app/features/catalog/domain/repositories/home_repository.dart';

class FakeHomeRepository implements HomeRepository {
  FakeHomeRepository({
    this.continueWatchingResult = const [],
    this.newEpisodesResult = const [],
    this.popularResult = const [],
    this.genresResult = const [],
    this.genreRowsResult = const {},
  });

  List<ContinueWatchingItem> continueWatchingResult;
  List<NewEpisode> newEpisodesResult;
  List<HomeTitle> popularResult;
  List<CatalogGenre> genresResult;
  Map<int, List<HomeTitle>> genreRowsResult;

  int continueWatchingCalls = 0;
  int newEpisodesCalls = 0;
  int popularCalls = 0;
  int genresCalls = 0;
  final Map<int, int> genreRowCalls = {};

  @override
  Future<List<ContinueWatchingItem>> continueWatching() async {
    continueWatchingCalls++;
    return continueWatchingResult;
  }

  @override
  Future<List<NewEpisode>> newEpisodes() async {
    newEpisodesCalls++;
    return newEpisodesResult;
  }

  @override
  Future<List<HomeTitle>> popularTitles({int? genreId}) async {
    if (genreId == null) {
      popularCalls++;
      return popularResult;
    }
    genreRowCalls.update(genreId, (calls) => calls + 1, ifAbsent: () => 1);
    return genreRowsResult[genreId] ?? const [];
  }

  @override
  Future<List<CatalogGenre>> catalogGenres() async {
    genresCalls++;
    return genresResult;
  }
}
