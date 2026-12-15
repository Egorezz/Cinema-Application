import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/presentation/shared/ui/catalog_failure_message.dart';
import 'package:material_ui/material_ui.dart';

class HomeRowError extends StatelessWidget {
  const HomeRowError({
    required this._title,
    required this._failure,
    required this._onRetry,
    super.key,
  });

  final String _title;
  final CatalogFailure _failure;
  final VoidCallback _onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_title, style: textTheme.titleLarge),
        const SizedBox(height: AppSpacing.s),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s,
          children: [
            Text(
              _failure.rowMessage,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            AppButton.text(label: AppStrings.retry, onPressed: _onRetry),
          ],
        ),
      ],
    );
  }
}
