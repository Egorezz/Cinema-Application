import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/widgets/status_view.dart';
import 'package:material_ui/material_ui.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({
    required this._message,
    super.key,
    this._title = AppStrings.errorTitle,
    this._onRetry,
    this._retryLabel = AppStrings.retry,
  });

  final String _message;
  final String _title;
  final VoidCallback? _onRetry;
  final String _retryLabel;

  @override
  Widget build(BuildContext context) {
    return StatusView(
      icon: Icons.error_outline,
      iconColor: AppColors.error,
      title: _title,
      message: _message,
      actionLabel: _onRetry == null ? null : _retryLabel,
      onAction: _onRetry,
    );
  }
}
