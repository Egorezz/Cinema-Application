import 'package:cinema_app/features/catalog/domain/entities/catalog_genre.dart';
import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/new_episode.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_catalog_genres.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_continue_watching.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_new_episodes.dart';
import 'package:cinema_app/features/catalog/domain/usecases/get_popular_titles.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_section.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit({
    required this._getContinueWatching,
    required this._getNewEpisodes,
    required this._getPopularTitles,
    required this._getCatalogGenres,
  }) : super(const HomeState());

  final GetContinueWatching _getContinueWatching;
  final GetNewEpisodes _getNewEpisodes;
  final GetPopularTitles _getPopularTitles;
  final GetCatalogGenres _getCatalogGenres;
  int _continueWatchingGeneration = 0;

  Future<void> load() async {
    emit(const HomeState());
    await Future.wait([
      _loadContinueWatching(),
      _loadNewEpisodes(),
      _loadPopular(),
      _loadGenres(),
    ]);
  }

  Future<void> loadGenreRow(int genreId) async {
    if (state.genreRows[genreId] is! HomeSectionIdle) return;
    await _loadGenreRow(genreId);
  }

  Future<void> retry() async {
    final current = state;
    final failedRows = [
      for (final MapEntry(:key, :value) in current.genreRows.entries)
        if (value is HomeSectionFailed) key,
    ];
    await Future.wait([
      if (current.continueWatching is HomeSectionFailed)
        _loadContinueWatching(),
      if (current.newEpisodes is HomeSectionFailed) _loadNewEpisodes(),
      if (current.popular is HomeSectionFailed) _loadPopular(),
      if (current.genres is HomeSectionFailed) _loadGenres(),
      for (final genreId in failedRows) _loadGenreRow(genreId),
    ]);
  }

  Future<void> refreshContinueWatching() => _loadContinueWatching();

  Future<void> _loadContinueWatching() {
    final generation = ++_continueWatchingGeneration;
    return _loadSection<ContinueWatchingItem>(
      _getContinueWatching.call,
      (section) => state.copyWith(continueWatching: section),
      isCurrent: () => generation == _continueWatchingGeneration,
    );
  }

  Future<void> _loadNewEpisodes() => _loadSection<NewEpisode>(
    _getNewEpisodes.call,
    (section) => state.copyWith(newEpisodes: section),
  );

  Future<void> _loadPopular() => _loadSection<HomeTitle>(
    _getPopularTitles.call,
    (section) => state.copyWith(popular: section),
  );

  Future<void> _loadGenreRow(int genreId) => _loadSection<HomeTitle>(
    () => _getPopularTitles(genreId: genreId),
    (section) =>
        state.copyWith(genreRows: {...state.genreRows, genreId: section}),
  );

  Future<void> _loadGenres() async {
    _emit(state.copyWith(genres: const HomeSectionLoading()));
    try {
      final genres = await _getCatalogGenres();
      _emit(
        state.copyWith(
          genres: HomeSectionLoaded<CatalogGenre>(genres),
          genreRows: {
            for (final genre in genres)
              genre.id: const HomeSectionIdle<HomeTitle>(),
          },
        ),
      );
    } on CatalogFailure catch (failure) {
      _emit(
        state.copyWith(
          genres: HomeSectionFailed<CatalogGenre>(failure),
          genreRows: const {},
        ),
      );
    }
  }

  Future<void> _loadSection<T>(
    Future<List<T>> Function() request,
    HomeState Function(HomeSection<T> section) update, {
    bool Function()? isCurrent,
  }) async {
    _emit(update(HomeSectionLoading<T>()));
    final result = await _fetch(request);
    if (isCurrent?.call() ?? true) _emit(update(result));
  }

  Future<HomeSection<T>> _fetch<T>(Future<List<T>> Function() request) async {
    try {
      return HomeSectionLoaded<T>(await request());
    } on CatalogFailure catch (failure) {
      return HomeSectionFailed<T>(failure);
    }
  }

  void _emit(HomeState next) {
    if (isClosed) return;
    emit(next);
  }
}
