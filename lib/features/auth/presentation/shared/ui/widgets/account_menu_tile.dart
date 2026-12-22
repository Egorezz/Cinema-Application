import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/account_menu_text.dart';
import 'package:material_ui/material_ui.dart';

class AccountMenuTile extends StatelessWidget {
  const AccountMenuTile({
    required this._icon,
    required this._label,
    required this._onTap,
    super.key,
  });

  final IconData _icon;
  final String _label;
  final VoidCallback _onTap;

  static const double _iconSize = 22;
  static const double _padding = 12;

  @override
  Widget build(BuildContext context) {
    const shape = RoundedRectangleBorder(
      side: BorderSide(color: AppColors.headerMenuBorder),
      borderRadius: BorderRadius.all(Radius.circular(AppSpacing.radiusM)),
    );
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.headerMenuRaised,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          hoverColor: AppColors.headerMenuHover,
          onTap: _onTap,
          child: Padding(
            padding: const EdgeInsets.all(_padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_icon, size: _iconSize, color: AppColors.onHeaderAccent),
                const SizedBox(height: AppSpacing.s),
                Text(
                  _label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.accountMenuLabel
                      ?.copyWith(color: AppColors.onHeader),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
