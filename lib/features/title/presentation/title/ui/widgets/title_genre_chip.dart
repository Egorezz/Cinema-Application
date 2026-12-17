import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

class TitleGenreChip extends StatelessWidget {
  const TitleGenreChip({required this._label, super.key});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(width: 1.5, color: AppColors.primary),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.m,
          vertical: AppSpacing.xs + 2,
        ),
        child: Text(
          _label,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
