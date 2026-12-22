import 'package:cinema_app/core/router/app_section.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/app_section_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AppBottomNavItem extends StatelessWidget {
  const AppBottomNavItem({
    required this._section,
    required this._isActive,
    super.key,
  });

  final AppSection _section;
  final bool _isActive;

  static const double _indicatorWidth = 56;
  static const double _indicatorHeight = 32;
  static const double _indicatorAlpha = 0.35;

  void _open(BuildContext context) => context.go(_section.location);

  @override
  Widget build(BuildContext context) {
    final color = _isActive ? AppColors.onHeader : AppColors.onHeaderMuted;
    return Semantics(
      button: true,
      selected: _isActive,
      label: _section.label,
      excludeSemantics: true,
      onTap: () => _open(context),
      child: InkWell(
        key: Key('bottom_nav_${_section.name}'),
        onTap: () => _open(context),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: _indicatorWidth,
                height: _indicatorHeight,
                decoration: BoxDecoration(
                  color: _isActive
                      ? AppColors.accent.withValues(alpha: _indicatorAlpha)
                      : null,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(_indicatorHeight / 2),
                  ),
                ),
                child: Icon(
                  _isActive ? _section.activeIcon : _section.icon,
                  color: color,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _section.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: _isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
