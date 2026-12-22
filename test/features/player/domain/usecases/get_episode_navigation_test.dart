import 'package:cinema_app/features/player/domain/entities/episode_navigation.dart';
import 'package:cinema_app/features/player/domain/usecases/get_episode_navigation.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/usecases/get_episode_season.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_episodes_repository.dart';
import '../../../../helpers/fake_player.dart';

void main() {
  test('TC202: neighbours are merged with the season, an unknown season leaves '
      'the title and season empty', () async {
    final navigation = FakeEpisodeNavigationRepository();
    final episodes = FakeEpisodesRepository();
    navigation.resultsById[2] = (previousId: 9, nextId: 6);
    episodes.seasonsByEpisode[2] = (titleId: 5, seasonNumber: 3);
    final getEpisodeNavigation = GetEpisodeNavigation(
      repository: navigation,
      getEpisodeSeason: GetEpisodeSeason(repository: episodes),
    );

    expect(
      await getEpisodeNavigation(2),
      const EpisodeNavigation(
        titleId: 5,
        seasonNumber: 3,
        previousId: 9,
        nextId: 6,
      ),
    );

    episodes.seasonsByEpisode.clear();

    expect(
      await getEpisodeNavigation(2),
      const EpisodeNavigation(previousId: 9, nextId: 6),
    );
  });

  test('TC221: a failed season lookup keeps the neighbours', () async {
    final navigation = FakeEpisodeNavigationRepository();
    navigation.resultsById[2] = (previousId: 9, nextId: 6);
    final episodes = FakeEpisodesRepository()
      ..seasonFailure = const TitleNetworkFailure();
    final getEpisodeNavigation = GetEpisodeNavigation(
      repository: navigation,
      getEpisodeSeason: GetEpisodeSeason(repository: episodes),
    );

    expect(
      await getEpisodeNavigation(2),
      const EpisodeNavigation(previousId: 9, nextId: 6),
    );
  });
}
