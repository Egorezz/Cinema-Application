import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/seek_direction.dart';
import 'package:material_ui/material_ui.dart';

class PlayerSeekHint extends StatelessWidget {
  const PlayerSeekHint({required this._direction, super.key});

  final SeekDirection _direction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isBackward = _direction == SeekDirection.backward;
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Align(
          alignment: isBackward ? Alignment.centerLeft : Alignment.centerRight,
          child: DecoratedBox(
            key: const Key('player_seek_hint'),
            decoration: BoxDecoration(
              color: AppColors.playerScrim,
              borderRadius: BorderRadius.circular(AppSpacing.radiusM),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.m,
                vertical: AppSpacing.s,
              ),
              child: Text(
                isBackward
                    ? PlayerStrings.seekBackwardHint
                    : PlayerStrings.seekForwardHint,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.onPlayer,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
