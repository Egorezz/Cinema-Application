import 'dart:async';

import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/return_path.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_cubit.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/ui/widgets/series_ended_label.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/ui/widgets/subscribe_button.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/ui/widgets/subscription_toggle.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class SubscriptionAction extends StatelessWidget {
  const SubscriptionAction({
    required this._titleId,
    required this._isEnded,
    required this._viewerId,
    required this._cubitFactory,
    super.key,
  });

  final int _titleId;
  final bool _isEnded;
  final String? _viewerId;
  final SubscriptionCubitFactory _cubitFactory;

  @override
  Widget build(BuildContext context) {
    if (_viewerId == null) {
      if (_isEnded) return const SeriesEndedLabel();
      return SubscribeButton(
        isSubscribed: false,
        onPressed: () => context.go(
          AppRoutes.login.withReturnTo(
            GoRouterState.of(context).uri.toString(),
          ),
        ),
      );
    }
    return BlocProvider<SubscriptionCubit>(
      key: ValueKey('subscription_${_titleId}_$_viewerId'),
      create: (_) {
        final cubit = _cubitFactory(_titleId);
        unawaited(cubit.load());
        return cubit;
      },
      child: SubscriptionToggle(isEnded: _isEnded),
    );
  }
}
