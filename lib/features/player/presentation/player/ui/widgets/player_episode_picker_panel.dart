import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_episode_picker_content.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_season_selector.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerEpisodePickerPanel extends StatelessWidget {
  const PlayerEpisodePickerPanel({
    required this._state,
    required this._currentEpisodeId,
    super.key,
  });

  final EpisodePickerState _state;
  final int _currentEpisodeId;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EpisodePickerCubit>();
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.header,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.m),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      PlayerStrings.episodes,
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.onPlayer,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('episode_picker_close'),
                    tooltip: PlayerStrings.closeEpisodes,
                    color: AppColors.onPlayer,
                    onPressed: cubit.dismiss,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            PlayerSeasonSelector(
              seasonNumbers: _state.seasonNumbers,
              selectedSeason: _state.selectedSeason,
              onSelected: cubit.selectSeason,
            ),
            Expanded(
              child: PlayerEpisodePickerContent(
                state: _state,
                currentEpisodeId: _currentEpisodeId,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
