import 'package:cinema_app/features/player/data/mappers/player_failure_mapper.dart';
import 'package:cinema_app/features/player/domain/repositories/episode_navigation_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SupabaseEpisodeNavigationRepositoryImpl
    implements EpisodeNavigationRepository {
  SupabaseEpisodeNavigationRepositoryImpl(
    this._client, {
    this._failures = const PlayerFailureMapper(),
  });

  final sb.SupabaseClient _client;
  final PlayerFailureMapper _failures;

  @override
  Future<({int? previousId, int? nextId})> neighbours(int episodeId) async {
    try {
      final params = {'p_episode_id': episodeId};
      final results = await Future.wait<Object?>([
        _client.rpc<dynamic>('get_prev_episode', params: params),
        _client.rpc<dynamic>('get_next_episode', params: params),
      ]);
      return (previousId: _number(results[0]), nextId: _number(results[1]));
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
  }

  int? _number(Object? value) => switch (value) {
    null => null,
    final num number => number.toInt(),
    _ => throw FormatException('Unexpected number: $value'),
  };
}
