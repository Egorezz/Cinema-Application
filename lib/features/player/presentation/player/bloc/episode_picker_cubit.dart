import 'dart:developer';

import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_state.dart';
import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/usecases/get_season_episodes.dart';
import 'package:cinema_app/features/title/domain/usecases/get_title_details.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EpisodePickerCubit extends Cubit<EpisodePickerState> {
  EpisodePickerCubit({
    required this._getTitleDetails,
    required this._getSeasonEpisodes,
  }) : super(const EpisodePickerState());

  final GetTitleDetails _getTitleDetails;
  final GetSeasonEpisodes _getSeasonEpisodes;
  int? _titleId;
  int _generation = 0;

  Future<void> open({required int titleId, required int seasonNumber}) {
    final knownSeasons = titleId == _titleId
        ? state.seasonNumbers
        : const <int>[];
    _titleId = titleId;
    return _load(titleId, seasonNumber, knownSeasons);
  }

  Future<void> selectSeason(int seasonNumber) async {
    if (seasonNumber == state.selectedSeason) return;
    await _reload(seasonNumber, shownEpisodes: state.episodes);
  }

  Future<void> retry() => _reload(state.selectedSeason);

  void dismiss() {
    _generation++;
    emit(
      EpisodePickerState(
        status: state.status,
        seasonNumbers: state.seasonNumbers,
        selectedSeason: state.selectedSeason,
        episodes: state.episodes,
        failure: state.failure,
      ),
    );
  }

  Future<void> _reload(
    int? seasonNumber, {
    List<Episode> shownEpisodes = const [],
  }) async {
    final titleId = _titleId;
    if (titleId == null || seasonNumber == null) return;
    await _load(
      titleId,
      seasonNumber,
      state.seasonNumbers,
      shownEpisodes: shownEpisodes,
    );
  }

  Future<void> _load(
    int titleId,
    int seasonNumber,
    List<int> knownSeasons, {
    List<Episode> shownEpisodes = const [],
  }) async {
    final generation = ++_generation;
    emit(
      EpisodePickerState(
        isOpen: true,
        seasonNumbers: knownSeasons,
        selectedSeason: seasonNumber,
        episodes: shownEpisodes,
      ),
    );
    final List<int> seasonNumbers;
    final List<Episode> episodes;
    try {
      final seasonsRequest = knownSeasons.isEmpty
          ? _fetchSeasonNumbers(titleId)
          : Future.syncValue(knownSeasons);
      final episodesRequest = _getSeasonEpisodes(
        titleId: titleId,
        seasonNumber: seasonNumber,
      );
      await Future.wait<Object>([seasonsRequest, episodesRequest]);
      seasonNumbers = await seasonsRequest;
      episodes = await episodesRequest;
    } on Object catch (error, stackTrace) {
      if (error is! TitleFailure) {
        log(
          'episode picker failed',
          name: 'player',
          error: error,
          stackTrace: stackTrace,
        );
      }
      if (_isStale(generation)) return;
      emit(
        EpisodePickerState(
          isOpen: true,
          status: EpisodePickerStatus.failure,
          seasonNumbers: knownSeasons,
          selectedSeason: seasonNumber,
          failure: error is TitleFailure ? error : const TitleUnknownFailure(),
        ),
      );
      return;
    }
    if (_isStale(generation)) return;
    emit(
      EpisodePickerState(
        isOpen: true,
        status: EpisodePickerStatus.success,
        seasonNumbers: seasonNumbers,
        selectedSeason: seasonNumber,
        episodes: episodes,
      ),
    );
  }

  Future<List<int>> _fetchSeasonNumbers(int titleId) async {
    final details = await _getTitleDetails(titleId);
    if (details == null) throw const TitleUnknownFailure();
    return details.seasonNumbers;
  }

  bool _isStale(int generation) => isClosed || generation != _generation;
}
