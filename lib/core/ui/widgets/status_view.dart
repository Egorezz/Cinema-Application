import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/app_button.dart';
import 'package:cinema_app/core/ui/widgets/content_container.dart';
import 'package:material_ui/material_ui.dart';

class StatusView extends StatelessWidget {
  const StatusView({
    required this._icon,
    required this._iconColor,
    required this._title,
    super.key,
    this._message,
    this._actionLabel,
    this._onAction,
  }) : assert(
         (_actionLabel == null) == (_onAction == null),
         'actionLabel and onAction must be given together',
       );

  static const double _iconSize = 48;

  final IconData _icon;
  final Color _iconColor;
  final String _title;
  final String? _message;
  final String? _actionLabel;
  final VoidCallback? _onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        child: ContentContainer(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.l),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_icon, size: _iconSize, color: _iconColor),
                const SizedBox(height: AppSpacing.m),
                Text(
                  _title,
                  style: textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                if (_message case final message?) ...[
                  const SizedBox(height: AppSpacing.s),
                  Text(
                    message,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                if ((_actionLabel, _onAction) case (
                  final label?,
                  final onAction?,
                )) ...[
                  const SizedBox(height: AppSpacing.l),
                  AppButton.primary(label: label, onPressed: onAction),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
