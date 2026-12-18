import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

class TitleSeasonMenuItem extends StatelessWidget {
  const TitleSeasonMenuItem({
    required this._label,
    required this._selected,
    required this._onTap,
    super.key,
  });

  static const double height = kMinInteractiveDimension;

  final String _label;
  final bool _selected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge?.copyWith(
      color: AppColors.primary,
      fontWeight: _selected ? FontWeight.w600 : null,
    );
    return ColoredBox(
      color: _selected ? theme.highlightColor : Colors.transparent,
      child: InkWell(
        onTap: _onTap,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(_label, style: style),
            ),
          ),
        ),
      ),
    );
  }
}
