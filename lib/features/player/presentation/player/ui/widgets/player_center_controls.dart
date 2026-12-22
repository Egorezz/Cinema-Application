import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/player/presentation/player/ui/phone_screen.dart';
import 'package:material_ui/material_ui.dart';

class PlayerCenterControls extends StatelessWidget {
  const PlayerCenterControls({
    required this._isPlaying,
    required this._onTogglePlay,
    required this._onSeekBackward,
    required this._onSeekForward,
    super.key,
  });

  static const double playButtonSize = 72;
  static const double _seekIconSize = 36;
  static const double _playIconSize = 56;

  final bool _isPlaying;
  final VoidCallback _onTogglePlay;
  final VoidCallback _onSeekBackward;
  final VoidCallback _onSeekForward;

  @override
  Widget build(BuildContext context) {
    final style = IconButton.styleFrom(
      backgroundColor: AppColors.playerScrim,
      foregroundColor: AppColors.onPlayer,
      shape: const CircleBorder(),
    );
    final showSeekButtons = !context.isPhoneScreen;
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showSeekButtons) ...[
            IconButton(
              key: const Key('player_rewind_button'),
              style: style,
              tooltip: PlayerStrings.seekBackward,
              onPressed: _onSeekBackward,
              iconSize: _seekIconSize,
              icon: const Icon(Icons.replay_10),
            ),
            const SizedBox(width: AppSpacing.l),
          ],
          IconButton(
            key: const Key('player_center_play_button'),
            style: style.copyWith(
              fixedSize: const WidgetStatePropertyAll(
                Size.square(playButtonSize),
              ),
            ),
            tooltip: _isPlaying ? PlayerStrings.pause : PlayerStrings.play,
            onPressed: _onTogglePlay,
            iconSize: _playIconSize,
            icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
          ),
          if (showSeekButtons) ...[
            const SizedBox(width: AppSpacing.l),
            IconButton(
              key: const Key('player_forward_button'),
              style: style,
              tooltip: PlayerStrings.seekForward,
              onPressed: _onSeekForward,
              iconSize: _seekIconSize,
              icon: const Icon(Icons.forward_10),
            ),
          ],
        ],
      ),
    );
  }
}
