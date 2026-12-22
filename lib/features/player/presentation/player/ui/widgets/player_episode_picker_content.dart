import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/episode_picker_failure_message.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_episode_picker_list.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerEpisodePickerContent extends StatelessWidget {
  const PlayerEpisodePickerContent({
    required this._state,
    required this._currentEpisodeId,
    super.key,
  });

  static const _transition = Duration(milliseconds: 250);
  static const double _reloadingOpacity = 0.4;

  final EpisodePickerState _state;
  final int _currentEpisodeId;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _transition;
    final textStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: AppColors.onPlayer);
    final isLoading = _state.status == EpisodePickerStatus.loading;
    return AnimatedSwitcher(
      duration: duration,
      child: switch (_state.status) {
        EpisodePickerStatus.failure => Center(
          key: const ValueKey(EpisodePickerStatus.failure),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.m),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  (_state.failure ?? const TitleUnknownFailure()).message,
                  style: textStyle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.m),
                AppButton.primary(
                  label: AppStrings.retry,
                  onPressed: context.read<EpisodePickerCubit>().retry,
                ),
              ],
            ),
          ),
        ),
        EpisodePickerStatus.loading when _state.episodes.isEmpty =>
          const Center(
            key: ValueKey(EpisodePickerStatus.loading),
            child: CircularProgressIndicator(
              key: Key('episode_picker_loading'),
            ),
          ),
        EpisodePickerStatus.success when _state.episodes.isEmpty => Center(
          key: const ValueKey(EpisodePickerStatus.success),
          child: Text(TitleStrings.noEpisodes, style: textStyle),
        ),
        _ => IgnorePointer(
          key: ValueKey(_state.episodes.first.seasonNumber),
          ignoring: isLoading,
          child: AnimatedOpacity(
            opacity: isLoading ? _reloadingOpacity : 1,
            duration: duration,
            child: LayoutBuilder(
              builder: (context, constraints) => PlayerEpisodePickerList(
                episodes: _state.episodes,
                currentEpisodeId: _currentEpisodeId,
                viewportHeight: constraints.maxHeight,
              ),
            ),
          ),
        ),
      },
    );
  }
}
