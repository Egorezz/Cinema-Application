import 'package:cinema_app/features/catalog/domain/entities/catalog_genre.dart';
import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/new_episode.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_section.dart';
import 'package:equatable/equatable.dart';

class HomeState extends Equatable {
  const HomeState({
    this.continueWatching = const HomeSectionLoading(),
    this.newEpisodes = const HomeSectionLoading(),
    this.popular = const HomeSectionLoading(),
    this.genres = const HomeSectionLoading(),
    this.genreRows = const {},
  });

  final HomeSection<ContinueWatchingItem> continueWatching;
  final HomeSection<NewEpisode> newEpisodes;
  final HomeSection<HomeTitle> popular;
  final HomeSection<CatalogGenre> genres;
  final Map<int, HomeSection<HomeTitle>> genreRows;

  List<HomeSection<Object?>> get _topSections => [
    continueWatching,
    newEpisodes,
    popular,
  ];

  bool get isLoading =>
      [..._topSections, genres].any((s) => s is HomeSectionLoading) ||
      genreRows.values.any((s) => s is HomeSectionLoading);

  bool get hasContent => [
    ..._topSections,
    ...genreRows.values,
  ].any((s) => s is HomeSectionLoaded && s.items.isNotEmpty);

  bool get hasIdleRows => genreRows.values.any((s) => s is HomeSectionIdle);

  CatalogFailure? get firstFailure {
    final ordered = [..._topSections, genres, ..._orderedGenreRows];
    for (final section in ordered) {
      if (section is HomeSectionFailed) return section.failure;
    }
    return null;
  }

  Iterable<HomeSection<HomeTitle>> get _orderedGenreRows {
    final loaded = genres;
    if (loaded is! HomeSectionLoaded<CatalogGenre>) return genreRows.values;
    return [for (final genre in loaded.items) ?genreRows[genre.id]];
  }

  bool get showFailurePage => !isLoading && !hasContent && firstFailure != null;

  bool get showEmptyPage =>
      !isLoading && !hasContent && firstFailure == null && !hasIdleRows;

  HomeState copyWith({
    HomeSection<ContinueWatchingItem>? continueWatching,
    HomeSection<NewEpisode>? newEpisodes,
    HomeSection<HomeTitle>? popular,
    HomeSection<CatalogGenre>? genres,
    Map<int, HomeSection<HomeTitle>>? genreRows,
  }) => HomeState(
    continueWatching: continueWatching ?? this.continueWatching,
    newEpisodes: newEpisodes ?? this.newEpisodes,
    popular: popular ?? this.popular,
    genres: genres ?? this.genres,
    genreRows: genreRows ?? this.genreRows,
  );

  @override
  List<Object?> get props => [
    continueWatching,
    newEpisodes,
    popular,
    genres,
    genreRows,
  ];
}
