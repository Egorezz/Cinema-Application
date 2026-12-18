import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/usecases/get_season_episodes.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fake_episodes_repository.dart';

void main() {
  const first = Episode(
    id: 1,
    seasonNumber: 2,
    episodeNumber: 1,
    isAired: true,
  );

  late FakeEpisodesRepository repository;

  setUp(() => repository = FakeEpisodesRepository(result: const [first]));

  EpisodesCubit build() => EpisodesCubit(
    titleId: 7,
    seasonNumber: 2,
    getSeasonEpisodes: GetSeasonEpisodes(repository: repository),
  );

  blocTest<EpisodesCubit, EpisodesState>(
    'TC6: load emits the episodes of its title and season',
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => const [
      EpisodesState(status: EpisodesStatus.success, episodes: [first]),
    ],
    verify: (_) => expect(repository.calls, [(7, 2)]),
  );

  blocTest<EpisodesCubit, EpisodesState>(
    'TC6: a failed load emits failure and retry emits loading then success',
    setUp: () => repository.failure = const TitleNetworkFailure(),
    build: build,
    act: (cubit) async {
      await cubit.load();
      repository.failure = null;
      await cubit.retry();
    },
    expect: () => const [
      EpisodesState(
        status: EpisodesStatus.failure,
        failure: TitleNetworkFailure(),
      ),
      EpisodesState(),
      EpisodesState(status: EpisodesStatus.success, episodes: [first]),
    ],
  );
}
