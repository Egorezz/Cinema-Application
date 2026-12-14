import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/widgets/status_view.dart';
import 'package:material_ui/material_ui.dart';

class OfflineView extends StatelessWidget {
  const OfflineView({super.key, this._onRetry});

  final VoidCallback? _onRetry;

  @override
  Widget build(BuildContext context) {
    return StatusView(
      icon: Icons.wifi_off,
      iconColor: AppColors.textSecondary,
      title: AppStrings.offlineTitle,
      message: AppStrings.offlineMessage,
      actionLabel: _onRetry == null ? null : AppStrings.retry,
      onAction: _onRetry,
    );
  }
}
