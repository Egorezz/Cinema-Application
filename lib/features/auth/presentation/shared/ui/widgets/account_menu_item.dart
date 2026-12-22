import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/account_menu_text.dart';
import 'package:material_ui/material_ui.dart';

enum _AccountMenuItemVariant { regular, danger }

class AccountMenuItem extends StatelessWidget {
  const AccountMenuItem.regular({
    required this._icon,
    required this._label,
    required this._onTap,
    super.key,
  }) : _variant = _AccountMenuItemVariant.regular;

  const AccountMenuItem.danger({
    required this._icon,
    required this._label,
    required this._onTap,
    super.key,
  }) : _variant = _AccountMenuItemVariant.danger;

  final IconData _icon;
  final String _label;
  final VoidCallback _onTap;
  final _AccountMenuItemVariant _variant;

  static const double _height = 48;
  static const double _iconSize = 20;

  @override
  Widget build(BuildContext context) {
    final (iconColor, textColor) = switch (_variant) {
      _AccountMenuItemVariant.regular => (
        AppColors.onHeaderMuted,
        AppColors.onHeader,
      ),
      _AccountMenuItemVariant.danger => (
        AppColors.onHeaderDanger,
        AppColors.onHeaderDanger,
      ),
    };
    return Semantics(
      button: true,
      child: InkWell(
        hoverColor: AppColors.headerMenuHover,
        onTap: _onTap,
        child: SizedBox(
          height: _height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
            child: Row(
              children: [
                Icon(_icon, size: _iconSize, color: iconColor),
                const SizedBox(width: AppSpacing.s + AppSpacing.xs),
                Expanded(
                  child: Text(
                    _label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.accountMenuLabel
                        ?.copyWith(color: textColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
