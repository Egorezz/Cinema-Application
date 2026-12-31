import 'package:cinema_app/core/l10n/subscription_strings.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_cubit.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_state.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/ui/subscription_failure_message.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/ui/widgets/series_ended_label.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/ui/widgets/subscribe_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SubscriptionToggle extends StatelessWidget {
  const SubscriptionToggle({required this._isEnded, super.key});

  static const _skeletonWidth = 140.0;
  static const _skeletonHeight = 44.0;

  final bool _isEnded;

  void _showSaveFailure(BuildContext context, SubscriptionState state) {
    final failure = state.saveFailure;
    if (failure == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failure.message)));
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SubscriptionCubit>();
    final isMobile = context.screenSize == ScreenSize.mobile;
    return BlocConsumer<SubscriptionCubit, SubscriptionState>(
      listenWhen: (previous, current) =>
          current.saveFailure != null &&
          previous.saveFailure != current.saveFailure,
      listener: _showSaveFailure,
      builder: (context, state) {
        final hasEndedAction = switch (state.status) {
          SubscriptionStatus.loading => false,
          SubscriptionStatus.failure => true,
          SubscriptionStatus.ready => state.isSubscribed || state.isSaving,
        };
        if (_isEnded && !hasEndedAction) return const SeriesEndedLabel();
        final action = switch (state.status) {
          SubscriptionStatus.loading => const Skeleton(
            key: Key('subscription_skeleton'),
            width: _skeletonWidth,
            height: _skeletonHeight,
          ),
          SubscriptionStatus.failure => IconButton.outlined(
            key: const Key('subscription_retry'),
            tooltip: SubscriptionStrings.loadFailed,
            onPressed: cubit.load,
            style: IconButton.styleFrom(
              foregroundColor: AppColors.onHeader,
              side: BorderSide(
                color: AppColors.onHeader.withValues(alpha: 0.6),
              ),
            ),
            icon: const Icon(Icons.refresh),
          ),
          SubscriptionStatus.ready => SubscribeButton(
            isSubscribed: _isEnded || state.isSubscribed,
            onPressed: state.isSaving ? null : cubit.toggle,
            label: _isEnded ? SubscriptionStrings.unsubscribe : null,
          ),
        };
        if (!_isEnded) return action;
        return Wrap(
          spacing: AppSpacing.s,
          runSpacing: AppSpacing.s,
          alignment: isMobile ? WrapAlignment.center : WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [const SeriesEndedLabel(), action],
        );
      },
    );
  }
}
