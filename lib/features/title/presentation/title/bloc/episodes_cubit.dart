import 'package:cinema_app/features/title/domain/entities/episode.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/usecases/get_season_episodes.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef EpisodesCubitFactory = EpisodesCubit Function(
  int titleId,
  int seasonNumber,
);

class EpisodesCubit extends Cubit<EpisodesState> {
  EpisodesCubit({
    required this._titleId,
    required this._seasonNumber,
    required this._getSeasonEpisodes,
  }) : super(const EpisodesState());

  final int _titleId;
  final int _seasonNumber;
  final GetSeasonEpisodes _getSeasonEpisodes;

  Future<void> load() async {
    if (state.status != EpisodesStatus.loading) emit(const EpisodesState());
    final List<Episode> episodes;
    try {
      episodes = await _fetch();
    } on TitleFailure catch (failure) {
      if (isClosed) return;
      emit(EpisodesState(status: EpisodesStatus.failure, failure: failure));
      return;
    }
    if (isClosed) return;
    emit(EpisodesState(status: EpisodesStatus.success, episodes: episodes));
  }

  Future<void> retry() => load();

  Future<List<Episode>> _fetch() =>
      _getSeasonEpisodes(titleId: _titleId, seasonNumber: _seasonNumber);
}
