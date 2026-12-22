import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_state.dart';
import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/usecases/get_season_episodes.dart';
import 'package:cinema_app/features/title/domain/usecases/get_title_details.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fake_episodes_repository.dart';
import '../../../../../helpers/fake_title_details_repository.dart';

void main() {
  const details = TitleDetails(
    id: 7,
    type: TitleType.series,
    title: 'Сериал',
    seasonNumbers: [1, 2],
  );
  const first = Episode(
    id: 1,
    seasonNumber: 1,
    episodeNumber: 1,
    isAired: true,
  );
  const second = Episode(
    id: 2,
    seasonNumber: 2,
    episodeNumber: 1,
    isAired: true,
  );
  const openLoading = EpisodePickerState(isOpen: true, selectedSeason: 1);
  const openSuccess = EpisodePickerState(
    isOpen: true,
    status: EpisodePickerStatus.success,
    seasonNumbers: [1, 2],
    selectedSeason: 1,
    episodes: [first],
  );
  const reloading = EpisodePickerState(
    isOpen: true,
    seasonNumbers: [1, 2],
    selectedSeason: 1,
  );
  const secondLoading = EpisodePickerState(
    isOpen: true,
    seasonNumbers: [1, 2],
    selectedSeason: 2,
  );
  const secondSuccess = EpisodePickerState(
    isOpen: true,
    status: EpisodePickerStatus.success,
    seasonNumbers: [1, 2],
    selectedSeason: 2,
    episodes: [second],
  );

  late FakeTitleDetailsRepository titles;
  late FakeEpisodesRepository episodes;

  setUp(() {
    titles = FakeTitleDetailsRepository(result: details);
    episodes = FakeEpisodesRepository();
    episodes.resultsBySeason[1] = const [first];
    episodes.resultsBySeason[2] = const [second];
  });

  EpisodePickerCubit build() => EpisodePickerCubit(
    getTitleDetails: GetTitleDetails(repository: titles),
    getSeasonEpisodes: GetSeasonEpisodes(repository: episodes),
  );

  blocTest<EpisodePickerCubit, EpisodePickerState>(
    'TC203: open loads the seasons and the episodes of the given season, a '
    'second open of the title refetches only the episodes',
    build: build,
    act: (cubit) async {
      await cubit.open(titleId: 7, seasonNumber: 1);
      await cubit.open(titleId: 7, seasonNumber: 1);
    },
    expect: () => const [openLoading, openSuccess, reloading, openSuccess],
    verify: (_) {
      expect(titles.calls, [7]);
      expect(episodes.calls, [(7, 1), (7, 1)]);
    },
  );

  blocTest<EpisodePickerCubit, EpisodePickerState>(
    'TC204: selectSeason loads the chosen season and ignores a late response '
    'of the previous one',
    build: build,
    act: (cubit) async {
      await cubit.open(titleId: 7, seasonNumber: 1);
      final gate = Completer<void>();
      episodes.gatesBySeason[1] = gate.future;
      final late = cubit.open(titleId: 7, seasonNumber: 1);
      await cubit.selectSeason(2);
      gate.complete();
      await late;
    },
    skip: 2,
    expect: () => const [reloading, secondLoading, secondSuccess],
  );

  blocTest<EpisodePickerCubit, EpisodePickerState>(
    'TC216: selectSeason keeps the shown episodes until the chosen season '
    'is loaded',
    build: build,
    act: (cubit) async {
      await cubit.open(titleId: 7, seasonNumber: 1);
      await cubit.selectSeason(2);
    },
    skip: 2,
    expect: () => const [
      EpisodePickerState(
        isOpen: true,
        seasonNumbers: [1, 2],
        selectedSeason: 2,
        episodes: [first],
      ),
      secondSuccess,
    ],
  );

  blocTest<EpisodePickerCubit, EpisodePickerState>(
    'TC205: a failed episodes request keeps the picker open and retry '
    'recovers',
    setUp: () => episodes.failure = const TitleNetworkFailure(),
    build: build,
    act: (cubit) async {
      await cubit.open(titleId: 7, seasonNumber: 1);
      episodes.failure = null;
      await cubit.retry();
    },
    expect: () => const [
      openLoading,
      EpisodePickerState(
        isOpen: true,
        status: EpisodePickerStatus.failure,
        selectedSeason: 1,
        failure: TitleNetworkFailure(),
      ),
      openLoading,
      openSuccess,
    ],
  );

  blocTest<EpisodePickerCubit, EpisodePickerState>(
    'TC205: a missing title is an unknown failure',
    setUp: () => titles.result = null,
    build: build,
    act: (cubit) => cubit.open(titleId: 7, seasonNumber: 1),
    expect: () => const [
      openLoading,
      EpisodePickerState(
        isOpen: true,
        status: EpisodePickerStatus.failure,
        selectedSeason: 1,
        failure: TitleUnknownFailure(),
      ),
    ],
  );

  blocTest<EpisodePickerCubit, EpisodePickerState>(
    'TC220: an unexpected error is an unknown failure',
    build: build,
    act: (cubit) {
      episodes.gatesBySeason[1] = Future.error(StateError('unexpected'));
      return cubit.open(titleId: 7, seasonNumber: 1);
    },
    expect: () => const [
      openLoading,
      EpisodePickerState(
        isOpen: true,
        status: EpisodePickerStatus.failure,
        selectedSeason: 1,
        failure: TitleUnknownFailure(),
      ),
    ],
  );

  blocTest<EpisodePickerCubit, EpisodePickerState>(
    'TC206: dismiss while loading closes the picker and the late response '
    'changes nothing',
    build: build,
    act: (cubit) async {
      final gate = Completer<void>();
      episodes.gatesBySeason[1] = gate.future;
      final late = cubit.open(titleId: 7, seasonNumber: 1);
      cubit.dismiss();
      gate.complete();
      await late;
    },
    expect: () => const [openLoading, EpisodePickerState(selectedSeason: 1)],
  );
}
