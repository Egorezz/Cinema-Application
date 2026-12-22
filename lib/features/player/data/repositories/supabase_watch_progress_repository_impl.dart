import 'package:cinema_app/features/player/data/mappers/player_failure_mapper.dart';
import 'package:cinema_app/features/player/data/mappers/watch_progress_mapper.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/watch_progress.dart';
import 'package:cinema_app/features/player/domain/repositories/watch_progress_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseWatchProgressRepositoryImpl implements WatchProgressRepository {
  SupabaseWatchProgressRepositoryImpl(
    this._client, {
    this._mapper = const WatchProgressMapper(),
    this._failures = const PlayerFailureMapper(),
  });

  static const _table = 'watch_progress';

  final sb.SupabaseClient _client;
  final WatchProgressMapper _mapper;
  final PlayerFailureMapper _failures;

  @override
  Future<WatchProgress?> progress(PlayerTarget target) async {
    final (column, id) = _key(target);
    try {
      final row = await _client
          .from(_table)
          .select('position_sec, duration_sec, is_finished')
          .eq(column, id)
          .maybeSingle();
      if (row == null) return null;
      return _mapper.progress(row);
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
  }

  @override
  Future<void> save(
    PlayerTarget target, {
    required int positionSec,
    required int durationSec,
    required bool markFinished,
  }) async {
    final (column, id) = _key(target);
    try {
      await _client.from(_table).upsert({
        column: id,
        'position_sec': positionSec,
        'duration_sec': durationSec,
        if (markFinished) 'is_finished': true,
      }, onConflict: 'user_id,$column');
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
  }

  (String, int) _key(PlayerTarget target) => switch (target) {
    EpisodeTarget(:final episodeId) => ('episode_id', episodeId),
    MovieTarget(:final titleId) => ('title_id', titleId),
  };
}
