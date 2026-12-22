import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

extension AccountMenuText on TextTheme {
  TextStyle? get accountMenuLabel => bodyLarge?.copyWith(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  TextStyle? get accountMenuHint =>
      bodySmall?.copyWith(fontSize: 13, color: AppColors.onHeaderMuted);
}
