import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class TitleWatchButton extends StatelessWidget {
  const TitleWatchButton({super.key});

  static const _buttonKey = Key('title_watch_button');
  static const skeletonKey = Key('title_watch_button_skeleton');
  static const _skeletonWidth = 168.0;
  static const _skeletonHeight = 44.0;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WatchButtonCubit, WatchButtonState>(
      builder: (context, state) => switch ((state.status, state.target)) {
        (WatchButtonStatus.loading, _) => const Skeleton(
          key: skeletonKey,
          width: _skeletonWidth,
          height: _skeletonHeight,
        ),
        (WatchButtonStatus.success, final EpisodeWatchTarget target)
            when target.isAired =>
          AppButton.primary(
            key: _buttonKey,
            icon: Icons.play_arrow,
            label: target.isContinuation
                ? TitleStrings.continueEpisode(
                    target.seasonNumber,
                    target.episodeNumber,
                  )
                : TitleStrings.watch,
            onPressed: () =>
                context.go(AppRoutes.watchEpisodeLocation(target.episodeId)),
          ),
        (WatchButtonStatus.success, final EpisodeWatchTarget target) =>
          AppButton.primary(
            key: _buttonKey,
            icon: Icons.play_arrow,
            label: switch (target.airDate) {
              final date? => TitleStrings.episodeReleasesOn(
                date,
                withYear: !target.airsInCurrentYear,
              ),
              null => TitleStrings.comingSoon,
            },
            onPressed: null,
          ),
        (WatchButtonStatus.success, final MovieWatchTarget target) =>
          AppButton.primary(
            key: _buttonKey,
            icon: Icons.play_arrow,
            label: target.isContinuation
                ? TitleStrings.continueWatching
                : TitleStrings.watch,
            onPressed: () =>
                context.go(AppRoutes.watchMovieLocation(target.titleId)),
          ),
        (WatchButtonStatus.success, null) ||
        (WatchButtonStatus.failure, _) => const SizedBox.shrink(),
      },
    );
  }
}
