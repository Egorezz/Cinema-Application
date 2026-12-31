import 'package:cinema_app/features/title/data/mappers/title_details_mapper.dart';
import 'package:cinema_app/features/title/data/mappers/title_failure_mapper.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/repositories/title_details_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseTitleDetailsRepositoryImpl implements TitleDetailsRepository {
  SupabaseTitleDetailsRepositoryImpl(
    this._client, {
    this._mapper = const TitleDetailsMapper(),
    this._failures = const TitleFailureMapper(),
  });

  static const _columns =
      'id, type, title, original_title, overview, poster_path, backdrop_path, '
      'year, rating, status, genres(id, name), seasons(season_number)';

  final sb.SupabaseClient _client;
  final TitleDetailsMapper _mapper;
  final TitleFailureMapper _failures;

  @override
  Future<TitleDetails?> getById(int id) async {
    final Map<String, dynamic>? row;
    try {
      row = await _client
          .from('titles')
          .select(_columns)
          .eq('id', id)
          .eq('is_published', true)
          .maybeSingle();
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
    if (row == null) return null;
    try {
      return _mapper.fromRow(row);
    } on FormatException {
      throw const TitleUnknownFailure();
    }
  }
}
