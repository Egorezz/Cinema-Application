import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_season_menu_item.dart';
import 'package:material_ui/material_ui.dart';

class TitleSeasonMenuPanel extends StatelessWidget {
  const TitleSeasonMenuPanel({
    required this._seasonNumbers,
    required this._selected,
    required this._onSelected,
    required this._minWidth,
    required this._maxHeight,
    super.key,
  });

  static const padding = EdgeInsets.symmetric(vertical: AppSpacing.xs);

  final List<int> _seasonNumbers;
  final int _selected;
  final ValueChanged<int> _onSelected;
  final double _minWidth;
  final double _maxHeight;

  static double heightFor(int count) =>
      count * TitleSeasonMenuItem.height + padding.vertical;

  @override
  Widget build(BuildContext context) {
    final menuTheme = PopupMenuTheme.of(context);
    return Material(
      color: menuTheme.color,
      surfaceTintColor: menuTheme.surfaceTintColor,
      elevation: menuTheme.elevation ?? 3,
      shape: menuTheme.shape,
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: _minWidth, maxHeight: _maxHeight),
        child: IntrinsicWidth(
          child: SingleChildScrollView(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final season in _seasonNumbers)
                  TitleSeasonMenuItem(
                    key: Key('season_item_$season'),
                    label: TitleStrings.season(season),
                    selected: season == _selected,
                    onTap: () => _onSelected(season),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
