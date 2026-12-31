import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_share_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_share_state.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_state.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_share_button.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_watch_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class TitleHeaderActions extends StatelessWidget {
  const TitleHeaderActions({
    required this._shareTitle,
    required this._sharePath,
    super.key,
    this._seriesAction,
  });

  final String _shareTitle;
  final String _sharePath;
  final Widget? _seriesAction;

  @override
  Widget build(BuildContext context) {
    final isMobile = context.screenSize == ScreenSize.mobile;
    final hasWatchButton = context.select<WatchButtonCubit, bool>(
      (cubit) => switch (cubit.state) {
        WatchButtonState(status: WatchButtonStatus.failure) => false,
        WatchButtonState(status: WatchButtonStatus.success, target: null) =>
          false,
        _ => true,
      },
    );
    final isSharing = context.select<TitleShareCubit, bool>(
      (cubit) => cubit.state.status == TitleShareStatus.sharing,
    );
    return Wrap(
      spacing: AppSpacing.s,
      runSpacing: AppSpacing.s,
      alignment: isMobile ? WrapAlignment.center : WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (hasWatchButton)
          const TitleWatchButton(key: Key('title_watch_button_slot')),
        ?_seriesAction,
        TitleShareButton(
          onPressed: isSharing
              ? null
              : () => context.read<TitleShareCubit>().share(
                  title: _shareTitle,
                  path: _sharePath,
                ),
        ),
      ],
    );
  }
}
