import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_state.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class TitlePage extends StatelessWidget {
  const TitlePage({super.key, this._headerActions = const []});

  final List<Widget> _headerActions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('title_page'),
      body: BlocBuilder<TitleCubit, TitleState>(
        builder: (context, state) => CustomScrollView(
          slivers: [
            AppSliverHeader(actions: _headerActions),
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
                  ),
                ),
                null => const SliverToBoxAdapter(child: SizedBox.shrink()),
              },
            },
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
          ],
        ),
      ),
    );
  }
}
