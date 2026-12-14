import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/widgets/status_view.dart';
import 'package:material_ui/material_ui.dart';

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    this._title = AppStrings.emptyTitle,
    this._message,
    this._actionLabel,
    this._onAction,
  }) : assert(
         (_actionLabel == null) == (_onAction == null),
         'actionLabel and onAction must be given together',
       );

  final String _title;
  final String? _message;
  final String? _actionLabel;
  final VoidCallback? _onAction;

  @override
  Widget build(BuildContext context) {
    return StatusView(
      icon: Icons.search_off,
      iconColor: AppColors.textSecondary,
      title: _title,
      message: _message,
      actionLabel: _actionLabel,
      onAction: _onAction,
    );
  }
}
