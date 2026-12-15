import 'package:cinema_app/features/catalog/data/mappers/catalog_failure_mapper.dart';
import 'package:cinema_app/features/catalog/data/mappers/home_row_mapper.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/domain/repositories/titles_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseTitlesRepositoryImpl implements TitlesRepository {
  SupabaseTitlesRepositoryImpl(
    this._client, {
    this._rows = const HomeRowMapper(),
    this._failures = const CatalogFailureMapper(),
  });

  final sb.SupabaseClient _client;
  final HomeRowMapper _rows;
  final CatalogFailureMapper _failures;

  @override
  Future<List<HomeTitle>> page({
    required int offset,
    required int limit,
    TitleType? type,
  }) async {
    final List<dynamic> rows;
    try {
      var query = _client
          .from('titles')
          .select('id, type, title, poster_path, year')
          .eq('is_published', true);
      if (type != null) {
        query = query.eq('type', switch (type) {
          TitleType.movie => 'movie',
          TitleType.series => 'series',
        });
      }
      rows = await query
          .order('rating', ascending: false, nullsFirst: false)
          .order('year', ascending: false, nullsFirst: false)
          .order('id', ascending: false)
          .range(offset, offset + limit - 1);
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
    try {
      return _rows.popularTitles(rows);
    } on FormatException {
      throw const CatalogUnknownFailure();
    }
  }
}
