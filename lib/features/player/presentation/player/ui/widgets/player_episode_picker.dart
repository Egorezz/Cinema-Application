import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_state.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_episode_picker_panel.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerEpisodePicker extends StatelessWidget {
  const PlayerEpisodePicker({required this._currentEpisodeId, super.key});

  static const double _sideWidth = 360;
  static const double _sheetHeightFactor = 0.6;
  static const _sheetRadius = BorderRadius.vertical(
    top: Radius.circular(AppSpacing.radiusM),
  );

  final int _currentEpisodeId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EpisodePickerCubit, EpisodePickerState>(
      builder: (context, state) {
        if (!state.isOpen) return const SizedBox.shrink();
        final isSheet = context.screenSize == ScreenSize.mobile;
        return Stack(
          fit: StackFit.expand,
          children: [
            ModalBarrier(
              key: const Key('episode_picker_barrier'),
              semanticsLabel: PlayerStrings.closeEpisodes,
              onDismiss: context.read<EpisodePickerCubit>().dismiss,
            ),
            Align(
              alignment: isSheet ? Alignment.bottomCenter : Alignment.topRight,
              child: SizedBox(
                key: Key(
                  isSheet ? 'episode_picker_sheet' : 'episode_picker_side',
                ),
                width: isSheet ? double.infinity : _sideWidth,
                height: isSheet
                    ? MediaQuery.sizeOf(context).height * _sheetHeightFactor
                    : double.infinity,
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: isSheet,
                  removeLeft: !isSheet,
                  child: ClipRRect(
                    borderRadius: isSheet ? _sheetRadius : BorderRadius.zero,
                    child: PlayerEpisodePickerPanel(
                      state: state,
                      currentEpisodeId: _currentEpisodeId,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
