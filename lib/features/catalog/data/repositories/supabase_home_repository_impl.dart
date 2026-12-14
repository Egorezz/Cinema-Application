import 'package:cinema_app/features/catalog/data/mappers/catalog_failure_mapper.dart';
import 'package:cinema_app/features/catalog/data/mappers/home_row_mapper.dart';
import 'package:cinema_app/features/catalog/domain/entities/catalog_genre.dart';
import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/new_episode.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/domain/repositories/home_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseHomeRepositoryImpl implements HomeRepository {
  SupabaseHomeRepositoryImpl(
    this._client, {
    this._rows = const HomeRowMapper(),
    this._failures = const CatalogFailureMapper(),
  });

  final sb.SupabaseClient _client;
  final HomeRowMapper _rows;
  final CatalogFailureMapper _failures;

  @override
  Future<List<ContinueWatchingItem>> continueWatching() {
    if (_client.auth.currentSession == null) return Future.syncValue(const []);
    return _call('get_continue_watching', _rows.continueWatching);
  }

  @override
  Future<List<NewEpisode>> newEpisodes() =>
      _call('get_new_episodes', _rows.newEpisodes);

  @override
  Future<List<HomeTitle>> popularTitles({int? genreId}) => _call(
    'get_popular_titles',
    _rows.popularTitles,
    params: genreId == null ? null : {'p_genre_id': genreId},
  );

  @override
  Future<List<CatalogGenre>> catalogGenres() =>
      _call('get_catalog_genres', _rows.genres);

  Future<List<T>> _call<T>(
    String function,
    List<T> Function(List<dynamic> rows) map, {
    Map<String, dynamic>? params,
  }) async {
    final List<dynamic> rows;
    try {
      rows = await _client.rpc<List<dynamic>>(function, params: params);
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
    try {
      return map(rows);
    } on FormatException {
      throw const CatalogUnknownFailure();
    }
  }
}
