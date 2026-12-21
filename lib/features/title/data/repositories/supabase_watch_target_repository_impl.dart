import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/data/mappers/title_failure_mapper.dart';
import 'package:cinema_app/features/title/data/mappers/watch_target_mapper.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/repositories/watch_target_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseWatchTargetRepositoryImpl implements WatchTargetRepository {
  SupabaseWatchTargetRepositoryImpl(
    this._client, {
    required this._mapper,
    this._failures = const TitleFailureMapper(),
  });

  final sb.SupabaseClient _client;
  final WatchTargetMapper _mapper;
  final TitleFailureMapper _failures;

  @override
  Future<WatchTarget?> getWatchTarget({
    required int titleId,
    required TitleType type,
  }) => switch (type) {
    TitleType.series => _episodeTarget(titleId),
    TitleType.movie => _movieTarget(titleId),
  };

  Future<EpisodeWatchTarget?> _episodeTarget(int titleId) async {
    final List<dynamic> rows;
    try {
      rows = await _client.rpc<List<dynamic>>(
        'get_resume_episode',
        params: {'p_title_id': titleId},
      );
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
    if (rows.isEmpty) return null;
    final first = rows.first;
    if (first is! Map<String, dynamic>) throw const TitleUnknownFailure();
    try {
      return _mapper.episodeFromRow(first);
    } on FormatException {
      throw const TitleUnknownFailure();
    }
  }

  Future<MovieWatchTarget> _movieTarget(int titleId) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return MovieWatchTarget(titleId: titleId, isContinuation: false);
    }
    final Map<String, dynamic>? row;
    try {
      row = await _client
          .from('watch_progress')
          .select('position_sec, is_finished')
          .eq('user_id', user.id)
          .eq('title_id', titleId)
          .maybeSingle();
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
    try {
      return _mapper.movieFromRow(titleId, row);
    } on FormatException {
      throw const TitleUnknownFailure();
    }
  }
}
