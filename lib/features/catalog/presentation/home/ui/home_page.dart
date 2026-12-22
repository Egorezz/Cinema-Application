import 'package:cinema_app/core/l10n/catalog_strings.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/domain/entities/catalog_genre.dart';
import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/new_episode.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_cubit.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_section.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_state.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/home_carousel_item.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/widgets/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, this._headerActions = const []});

  static const int _genreSkeletonCount = 2;

  final List<Widget> _headerActions;

  HomeCarouselItem _continueItem(
    BuildContext context,
    ContinueWatchingItem item,
  ) {
    final episodeId = item.episodeId;
    final isEpisode = item.type == TitleType.series && episodeId != null;
    final location = isEpisode
        ? AppRoutes.watchEpisodeLocation(episodeId)
        : AppRoutes.watchMovieLocation(item.titleId);
    final (season, episode) = (item.seasonNumber, item.episodeNumber);
    return HomeCarouselItem(
      key: Key('home_item_continue_${item.titleId}'),
      title: item.title,
      posterPath: item.posterPath,
      subtitle: switch ((isEpisode, season, episode)) {
        (true, final int s, final int e) => CatalogStrings.episodeShort(s, e),
        (true, _, _) => null,
        (false, _, _) => CatalogStrings.movie,
      },
      onTap: () => context.go(location),
    );
  }

  HomeCarouselItem _newEpisodeItem(BuildContext context, NewEpisode item) =>
      HomeCarouselItem(
        key: Key('home_item_new_${item.episodeId}'),
        title: item.title,
        posterPath: item.posterPath,
        subtitle: CatalogStrings.episodeShort(
          item.seasonNumber,
          item.episodeNumber,
        ),
        onTap: () => context.go(
          AppRoutes.titleLocation(item.titleId, season: item.seasonNumber),
        ),
      );

  HomeCarouselItem _titleItem(
    BuildContext context,
    HomeTitle item, {
    required String row,
  }) => HomeCarouselItem(
    key: Key('home_item_${row}_${item.id}'),
    title: item.title,
    posterPath: item.posterPath,
    subtitle: item.year?.toString(),
    onTap: () => context.go(AppRoutes.titleLocation(item.id)),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('home_page'),
      bottomNavigationBar: AppBottomNav.forScreen(context),
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          final cubit = context.read<HomeCubit>();
          final footer = ContentContainer(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.m),
              child: Center(
                child: AppButton.text(
                  label: AppStrings.aboutLink,
                  onPressed: () => context.go(AppRoutes.about),
                ),
              ),
            ),
          );
          final failure = state.firstFailure;
          return CustomScrollView(
            key: const Key('home_scroll'),
            slivers: [
              AppSliverHeader(showSections: true, actions: _headerActions),
              if (state.showFailurePage && failure != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    children: [
                      Expanded(
                        child: FailureView(
                          failure: failure,
                          onRetry: cubit.retry,
                        ),
                      ),
                      footer,
                    ],
                  ),
                )
              else if (state.showEmptyPage)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    children: [
                      const Expanded(
                        child: EmptyView(title: CatalogStrings.homeEmpty),
                      ),
                      footer,
                    ],
                  ),
                )
              else ...[
                const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.m)),
                SliverList.list(
                  children: [
                    HomeSectionRow<ContinueWatchingItem>(
                      section: state.continueWatching,
                      title: CatalogStrings.continueWatching,
                      toItem: (item) => _continueItem(context, item),
                      onRetry: cubit.retry,
                    ),
                    HomeSectionRow<NewEpisode>(
                      section: state.newEpisodes,
                      title: CatalogStrings.newEpisodes,
                      toItem: (item) => _newEpisodeItem(context, item),
                      onRetry: cubit.retry,
                    ),
                    HomeSectionRow<HomeTitle>(
                      section: state.popular,
                      title: CatalogStrings.popular,
                      toItem: (item) =>
                          _titleItem(context, item, row: 'popular'),
                      onRetry: cubit.retry,
                    ),
                  ],
                ),
                switch (state.genres) {
                  HomeSectionLoaded<CatalogGenre>(:final items) =>
                    SliverList.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final genre = items[index];
                        return GenreRowLoader(
                          key: ValueKey('genre_row_${genre.id}'),
                          genreId: genre.id,
                          title: genre.name,
                          toItem: (item) => _titleItem(
                            context,
                            item,
                            row: 'genre${genre.id}',
                          ),
                        );
                      },
                    ),
                  HomeSectionFailed<CatalogGenre>(:final failure) =>
                    SliverToBoxAdapter(
                      child: ContentContainer(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.l),
                          child: HomeRowError(
                            title: CatalogStrings.genres,
                            failure: failure,
                            onRetry: cubit.retry,
                          ),
                        ),
                      ),
                    ),
                  HomeSectionIdle<CatalogGenre>() ||
                  HomeSectionLoading<CatalogGenre>() => SliverList.list(
                    children: [
                      for (var i = 0; i < _genreSkeletonCount; i++)
                        const ContentContainer(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: AppSpacing.l),
                            child: HomeCarouselSkeleton(),
                          ),
                        ),
                    ],
                  ),
                },
                SliverToBoxAdapter(child: footer),
              ],
            ],
          );
        },
      ),
    );
  }
}
