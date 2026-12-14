import 'package:cinema_app/features/catalog/domain/entities/catalog_genre.dart';
import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/new_episode.dart';

abstract interface class HomeRepository {
  Future<List<ContinueWatchingItem>> continueWatching();

  Future<List<NewEpisode>> newEpisodes();

  Future<List<HomeTitle>> popularTitles({int? genreId});

  Future<List<CatalogGenre>> catalogGenres();
}
