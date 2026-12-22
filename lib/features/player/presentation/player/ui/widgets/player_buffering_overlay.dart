import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/player_center_controls.dart';
import 'package:material_ui/material_ui.dart';

class PlayerBufferingOverlay extends StatelessWidget {
  const PlayerBufferingOverlay({required this._hasBackdrop, super.key});

  static const double _strokeWidth = 5;
  static const double _trackOpacity = 0.25;

  final bool _hasBackdrop;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _hasBackdrop ? AppColors.playerScrim : null,
          ),
          child: SizedBox.square(
            dimension: PlayerCenterControls.playButtonSize,
            child: CircularProgressIndicator(
              key: const Key('player_buffering'),
              strokeWidth: _strokeWidth,
              strokeAlign: BorderSide.strokeAlignInside,
              color: AppColors.onPlayer,
              backgroundColor: AppColors.onPlayer.withValues(
                alpha: _trackOpacity,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
