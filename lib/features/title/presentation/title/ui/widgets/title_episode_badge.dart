import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

enum _TitleEpisodeBadgeVariant { info, watched }

class TitleEpisodeBadge extends StatelessWidget {
  const TitleEpisodeBadge.info({required this._label, super.key})
    : _icon = null,
      _variant = _TitleEpisodeBadgeVariant.info;

  const TitleEpisodeBadge.watched({required this._label, super.key})
    : _icon = Icons.check,
      _variant = _TitleEpisodeBadgeVariant.watched;

  static const double _iconSize = 14;

  final String _label;
  final IconData? _icon;
  final _TitleEpisodeBadgeVariant _variant;

  Color get _background => switch (_variant) {
    _TitleEpisodeBadgeVariant.info => AppColors.playerScrim,
    _TitleEpisodeBadgeVariant.watched => AppColors.surface,
  };

  Color get _foreground => switch (_variant) {
    _TitleEpisodeBadgeVariant.info => AppColors.onPlayer,
    _TitleEpisodeBadgeVariant.watched => AppColors.primary,
  };

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: _foreground,
      fontWeight: _variant == _TitleEpisodeBadgeVariant.watched
          ? FontWeight.w600
          : null,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusS),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_icon case final icon?) ...[
              Icon(icon, size: _iconSize, color: _foreground),
              const SizedBox(width: AppSpacing.xs),
            ],
            Text(_label, style: style),
          ],
        ),
      ),
    );
  }
}
