import 'dart:async';

import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_share_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_share_state.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_state.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class TitlePage extends StatelessWidget {
  const TitlePage({
    required this._episodesCubitFactory,
    required this._watchButtonCubitFactory,
    super.key,
    this._seriesActionBuilder,
    this._viewerId,
    this._selectedSeason,
    this._headerActions = const [],
  });

  final EpisodesCubitFactory _episodesCubitFactory;
  final WatchButtonCubitFactory _watchButtonCubitFactory;
  final Widget Function(TitleDetails details)? _seriesActionBuilder;
  final String? _viewerId;
  final int? _selectedSeason;
  final List<Widget> _headerActions;

  int _effectiveSeason(TitleDetails details) => switch (_selectedSeason) {
    final season? when details.seasonNumbers.contains(season) => season,
    _ => details.seasonNumbers.first,
  };

  int? _sharedSeason(TitleDetails details) => switch (_selectedSeason) {
    final season?
        when details.type == TitleType.series &&
            details.seasonNumbers.contains(season) =>
      season,
    _ => null,
  };

  void _showShareResult(BuildContext context, TitleShareState state) {
    final message = switch (state.status) {
      TitleShareStatus.copied => TitleStrings.linkCopied,
      TitleShareStatus.failed => TitleStrings.shareFailed,
      _ => null,
    };
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TitleShareCubit, TitleShareState>(
      listener: _showShareResult,
      child: Scaffold(
        key: const Key('title_page'),
        bottomNavigationBar: AppBottomNav.forScreen(context),
        body: BlocBuilder<TitleCubit, TitleState>(
          builder: (context, state) => CustomScrollView(
            slivers: [
              AppSliverHeader(showSections: true, actions: _headerActions),
              switch (state.status) {
                TitleStatus.loading => const SliverToBoxAdapter(
                  child: TitleHeaderSkeleton(key: Key('title_header_skeleton')),
                ),
                TitleStatus.failure => SliverFillRemaining(
                  hasScrollBody: false,
                  child: FailureView(
                    failure: state.failure ?? const TitleUnknownFailure(),
                    onRetry: context.read<TitleCubit>().retry,
                  ),
                ),
                TitleStatus.notFound => SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyView(
                    key: const Key('title_not_found'),
                    title: TitleStrings.notFoundTitle,
                    message: TitleStrings.notFoundMessage,
                    actionLabel: AppStrings.toHome,
                    onAction: () => context.go(AppRoutes.home),
                  ),
                ),
                TitleStatus.success => switch (state.details) {
                  final details? => SliverToBoxAdapter(
                    child: TitleHeader(
                      key: const Key('title_header'),
                      details: details,
                      action: BlocProvider<WatchButtonCubit>(
                        key: ValueKey(
                          'watch_${details.id}_${_viewerId ?? 'guest'}',
                        ),
                        create: (_) {
                          final cubit = _watchButtonCubitFactory(
                            details.id,
                            details.type,
                          );
                          unawaited(cubit.load());
                          return cubit;
                        },
                        child: TitleHeaderActions(
                          shareTitle: details.title,
                          seriesAction: details.type == TitleType.series
                              ? _seriesActionBuilder?.call(details)
                              : null,
                          sharePath: AppRoutes.titleLocation(
                            details.id,
                            season: _sharedSeason(details),
                          ),
                        ),
                      ),
                    ),
                  ),
                  null => const SliverToBoxAdapter(child: SizedBox.shrink()),
                },
              },
              if (state.details case final details?
                  when state.status == TitleStatus.success &&
                      details.type == TitleType.series &&
                      details.seasonNumbers.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.l),
                    child: ContentContainer(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TitleSeasonPicker(
                          key: const Key('title_season_picker'),
                          seasonNumbers: details.seasonNumbers,
                          selected: _effectiveSeason(details),
                          onSelected: (season) => context.go(
                            AppRoutes.titleLocation(details.id, season: season),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.only(top: AppSpacing.l),
                  sliver: BlocProvider<EpisodesCubit>(
                    key: ValueKey(
                      'episodes_${details.id}_${_effectiveSeason(details)}_'
                      '${_viewerId ?? 'guest'}',
                    ),
                    create: (_) {
                      final cubit = _episodesCubitFactory(
                        details.id,
                        _effectiveSeason(details),
                      );
                      unawaited(cubit.load());
                      return cubit;
                    },
                    child: const TitleEpisodeList(
                      key: Key('title_episode_list'),
                    ),
                  ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
            ],
          ),
        ),
      ),
    );
  }
}
