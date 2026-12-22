import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

class AccountMenuSecondaryButton extends StatelessWidget {
  const AccountMenuSecondaryButton({
    required this._label,
    required this._onPressed,
    super.key,
  });

  final String _label;
  final VoidCallback _onPressed;

  static const double _height = 40;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.onHeader,
        side: const BorderSide(color: AppColors.headerMenuBorder),
        minimumSize: const Size(64, _height),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppSpacing.radiusS)),
        ),
      ),
      onPressed: _onPressed,
      child: Text(_label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}
