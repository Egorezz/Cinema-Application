import 'package:cinema_app/features/player/data/mappers/player_failure_mapper.dart';
import 'package:cinema_app/features/player/data/mappers/video_source_mapper.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/repositories/video_source_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseVideoSourceRepositoryImpl implements VideoSourceRepository {
  SupabaseVideoSourceRepositoryImpl(
    this._client, {
    this._mapper = const VideoSourceMapper(),
    this._failures = const PlayerFailureMapper(),
  });

  final sb.SupabaseClient _client;
  final VideoSourceMapper _mapper;
  final PlayerFailureMapper _failures;

  @override
  Future<List<VideoSource>> sources(PlayerTarget target) async {
    final List<dynamic> rows;
    try {
      rows = await _client.rpc<List<dynamic>>(
        'get_video_sources',
        params: switch (target) {
          EpisodeTarget(:final episodeId) => {'p_episode_id': episodeId},
          MovieTarget(:final titleId) => {'p_title_id': titleId},
        },
      );
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
    return _mapper.sources(rows);
  }
}
