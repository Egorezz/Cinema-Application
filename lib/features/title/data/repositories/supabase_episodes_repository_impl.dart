import 'package:cinema_app/features/title/data/mappers/episode_mapper.dart';
import 'package:cinema_app/features/title/data/mappers/title_failure_mapper.dart';
import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/repositories/episodes_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseEpisodesRepositoryImpl implements EpisodesRepository {
  SupabaseEpisodesRepositoryImpl(
    this._client, {
    required this._mapper,
    this._failures = const TitleFailureMapper(),
  });

  static const _columns =
      'id, episode_number, name, still_path, runtime, air_date, '
      'seasons!inner(season_number, title_id, '
      'titles!inner(backdrop_path, is_published))';
  static const _columnsWithProgress =
      '$_columns, watch_progress(position_sec, duration_sec, is_finished)';
  static const _seasonColumns =
      'seasons!inner(season_number, title_id, titles!inner(is_published))';

  final sb.SupabaseClient _client;
  final EpisodeMapper _mapper;
  final TitleFailureMapper _failures;

  @override
  Future<List<Episode>> getSeasonEpisodes({
    required int titleId,
    required int seasonNumber,
  }) async {
    final List<Map<String, dynamic>> rows;
    try {
      rows = await _client
          .from('episodes')
          .select(
            _client.auth.currentUser == null ? _columns : _columnsWithProgress,
          )
          .eq('seasons.title_id', titleId)
          .eq('seasons.season_number', seasonNumber)
          .eq('seasons.titles.is_published', true)
          .order('episode_number', ascending: true);
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
    try {
      return [for (final row in rows) _mapper.fromRow(row)];
    } on FormatException {
      throw const TitleUnknownFailure();
    }
  }

  @override
  Future<({int titleId, int seasonNumber})?> getEpisodeSeason(
    int episodeId,
  ) async {
    final Map<String, dynamic>? row;
    try {
      row = await _client
          .from('episodes')
          .select(_seasonColumns)
          .eq('id', episodeId)
          .eq('seasons.titles.is_published', true)
          .maybeSingle();
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
    if (row == null) return null;
    try {
      return _mapper.seasonFromRow(row);
    } on FormatException {
      throw const TitleUnknownFailure();
    }
  }
}
