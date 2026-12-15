import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/presentation/shared/ui/catalog_failure_message.dart';
import 'package:material_ui/material_ui.dart';

class TitlesLoadMoreFooter extends StatelessWidget {
  const TitlesLoadMoreFooter({
    required this._isLoadingMore,
    required this._onRetry,
    super.key,
    this._failure,
  });

  final bool _isLoadingMore;
  final CatalogFailure? _failure;
  final VoidCallback _onRetry;

  @override
  Widget build(BuildContext context) {
    if (_isLoadingMore) {
      return const Padding(
        key: Key('titles_load_more'),
        padding: EdgeInsets.symmetric(vertical: AppSpacing.l),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final failure = _failure;
    if (failure == null) return const SizedBox.shrink();
    return Padding(
      key: const Key('titles_load_more_error'),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.l),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.s,
        children: [
          Text(
            failure.rowMessage,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
          AppButton.text(label: AppStrings.retry, onPressed: _onRetry),
        ],
      ),
    );
  }
}
