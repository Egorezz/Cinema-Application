import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_state.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_episode_card.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_episode_card_skeleton.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_episode_grid.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class TitleEpisodeList extends StatelessWidget {
  const TitleEpisodeList({super.key});

  static const int _skeletonCount = 3;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EpisodesCubit, EpisodesState>(
      builder: (context, state) => switch (state.status) {
        EpisodesStatus.loading => TitleEpisodeGrid(
          itemCount: _skeletonCount,
          itemBuilder: (context, _) =>
              const TitleEpisodeCardSkeleton(key: Key('episode_card_skeleton')),
        ),
        EpisodesStatus.failure => SliverToBoxAdapter(
          child: FailureView(
            failure: state.failure ?? const TitleUnknownFailure(),
            onRetry: context.read<EpisodesCubit>().retry,
          ),
        ),
        EpisodesStatus.success when state.episodes.isEmpty =>
          const SliverToBoxAdapter(
            child: EmptyView(
              key: Key('episodes_empty'),
              title: TitleStrings.noEpisodes,
            ),
          ),
        EpisodesStatus.success => TitleEpisodeGrid(
          itemCount: state.episodes.length,
          itemBuilder: (_, index) {
            final episode = state.episodes[index];
            return TitleEpisodeCard(
              key: Key('episode_card_${episode.id}'),
              episode: episode,
              onTap: episode.isAired
                  ? () => context.go(AppRoutes.watchEpisodeLocation(episode.id))
                  : null,
            );
          },
        ),
      },
    );
  }
}
