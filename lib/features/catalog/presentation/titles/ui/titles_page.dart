import 'dart:async';

import 'package:cinema_app/core/l10n/catalog_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/presentation/titles/bloc/titles_cubit.dart';
import 'package:cinema_app/features/catalog/presentation/titles/bloc/titles_state.dart';
import 'package:cinema_app/features/catalog/presentation/titles/ui/widgets/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class TitlesPage extends StatefulWidget {
  const TitlesPage({super.key, this._type, this._headerActions = const []});

  final TitleType? _type;
  final List<Widget> _headerActions;

  @override
  State<TitlesPage> createState() => _TitlesPageState();
}

class _TitlesPageState extends State<TitlesPage> {
  static const double _loadMoreThreshold = 800;
  static const int _skeletonCount = 12;

  final ScrollController _controller = ScrollController();

  String get _heading => switch (widget._type) {
    TitleType.movie => CatalogStrings.movies,
    TitleType.series => CatalogStrings.series,
    null => CatalogStrings.allTitles,
  };

  @override
  void initState() {
    super.initState();
    _controller.addListener(_maybeLoadMore);
    _scheduleLoadMoreCheck();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scheduleLoadMoreCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeLoadMore();
    });
  }

  void _maybeLoadMore() {
    if (!_controller.hasClients) return;
    final cubit = context.read<TitlesCubit>();
    if (!cubit.state.canLoadMore) return;
    final position = _controller.position;
    if (!position.hasContentDimensions) return;
    if (position.extentAfter >= _loadMoreThreshold) return;
    unawaited(cubit.loadMore());
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      key: const Key('titles_page'),
      bottomNavigationBar: AppBottomNav.forScreen(context),
      body: BlocConsumer<TitlesCubit, TitlesState>(
        listenWhen: (previous, current) => current.canLoadMore,
        listener: (context, state) => _scheduleLoadMoreCheck(),
        builder: (context, state) {
          final cubit = context.read<TitlesCubit>();
          return CustomScrollView(
            key: const Key('titles_scroll'),
            controller: _controller,
            slivers: [
              AppSliverHeader(
                showSections: true,
                actions: widget._headerActions,
              ),
              SliverToBoxAdapter(
                child: ContentContainer(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.m),
                    child: Text(_heading, style: textTheme.headlineSmall),
                  ),
                ),
              ),
              ...switch (state.status) {
                TitlesStatus.loading => [
                  ResponsiveSliverGrid(
                    key: const Key('titles_skeleton'),
                    itemCount: _skeletonCount,
                    itemBuilder: (context, index) => const PosterCardSkeleton(),
                  ),
                ],
                TitlesStatus.failure => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: FailureView(
                      failure: state.failure ?? const CatalogUnknownFailure(),
                      onRetry: cubit.retry,
                    ),
                  ),
                ],
                TitlesStatus.success when state.items.isEmpty => [
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyView(),
                  ),
                ],
                TitlesStatus.success => [
                  ResponsiveSliverGrid(
                    itemCount: state.items.length,
                    itemBuilder: (context, index) {
                      final item = state.items[index];
                      return PosterCard(
                        key: Key('titles_item_${item.id}'),
                        title: item.title,
                        posterPath: item.posterPath,
                        subtitle: item.year?.toString(),
                        onTap: () =>
                            context.go(AppRoutes.titleLocation(item.id)),
                      );
                    },
                  ),
                  SliverToBoxAdapter(
                    child: ContentContainer(
                      child: TitlesLoadMoreFooter(
                        isLoadingMore: state.isLoadingMore,
                        failure: state.loadMoreFailure,
                        onRetry: cubit.retry,
                      ),
                    ),
                  ),
                ],
              },
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
            ],
          );
        },
      ),
    );
  }
}
