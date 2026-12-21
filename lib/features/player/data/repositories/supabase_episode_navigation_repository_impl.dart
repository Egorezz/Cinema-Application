import 'package:cinema_app/features/player/data/mappers/player_failure_mapper.dart';
import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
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
  Future<EpisodeNavigation> navigation(int episodeId) async {
    try {
      final params = {'p_episode_id': episodeId};
      final results = await Future.wait<Object?>([
        _client.rpc<dynamic>('get_prev_episode', params: params),
        _client.rpc<dynamic>('get_next_episode', params: params),
        _client
            .from('episodes')
            .select('seasons!inner(title_id, season_number)')
            .eq('id', episodeId)
            .maybeSingle(),
      ]);
      final season = switch (results[2]) {
        null => null,
        final Map<String, dynamic> row => row['seasons'],
        final other => throw FormatException('Unexpected row: $other'),
      };
      return EpisodeNavigation(
        titleId: _number(_seasonField(season, 'title_id')),
        seasonNumber: _number(_seasonField(season, 'season_number')),
        previousId: _number(results[0]),
        nextId: _number(results[1]),
      );
    } on Object catch (error) {
      throw _failures.fromRequestError(error);
    }
  }

  Object? _seasonField(Object? season, String key) => switch (season) {
    null => null,
    final Map<String, dynamic> map => map[key],
    _ => throw FormatException('Unexpected season: $season'),
  };

  int? _number(Object? value) => switch (value) {
    null => null,
    final num number => number.toInt(),
    _ => throw FormatException('Unexpected number: $value'),
  };
}
