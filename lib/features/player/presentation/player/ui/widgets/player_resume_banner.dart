import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/app_button.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/ui/duration_format.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PlayerResumeBanner extends StatelessWidget {
  const PlayerResumeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final offer = context.select<PlayerCubit, Duration?>(
      (cubit) => cubit.state.resumeOffer,
    );
    if (offer == null) return const SizedBox.shrink();
    final cubit = context.read<PlayerCubit>();
    final textStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: AppColors.onPlayer);
    return DecoratedBox(
      key: const Key('player_resume_banner'),
      decoration: BoxDecoration(
        color: AppColors.playerScrim,
        borderRadius: BorderRadius.circular(AppSpacing.radiusM),
      ),
      child: Padding(
        padding: const EdgeInsets.only(
          left: AppSpacing.m,
          top: AppSpacing.xs,
          bottom: AppSpacing.xs,
          right: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                PlayerStrings.resumePrompt(offer.playerTime),
                style: textStyle,
              ),
            ),
            const SizedBox(width: AppSpacing.s),
            AppButton.primary(
              label: PlayerStrings.resume,
              onPressed: cubit.acceptResume,
            ),
            IconButton(
              tooltip: PlayerStrings.dismissResume,
              color: AppColors.onPlayer,
              onPressed: cubit.dismissResume,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
