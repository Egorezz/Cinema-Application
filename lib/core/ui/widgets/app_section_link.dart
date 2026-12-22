import 'package:cinema_app/core/router/app_section.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/app_section_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AppSectionLink extends StatelessWidget {
  const AppSectionLink({
    required this._section,
    required this._isActive,
    super.key,
  });

  final AppSection _section;
  final bool _isActive;

  static const double _minHeight = 44;
  static const double _barHeight = 4;
  static const double _barGap = 4;
  static const double _horizontalPadding = 12;

  void _open(BuildContext context) => context.go(_section.location);

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall?.copyWith(
      color: _isActive ? AppColors.onHeader : AppColors.onHeaderMuted,
      fontWeight: _isActive ? FontWeight.w700 : FontWeight.w500,
    );
    return Semantics(
      link: true,
      selected: _isActive,
      label: _section.label,
      excludeSemantics: true,
      onTap: () => _open(context),
      child: InkWell(
        key: Key('nav_link_${_section.name}'),
        borderRadius: BorderRadius.circular(AppSpacing.radiusS),
        onTap: () => _open(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
            child: Align(
              widthFactor: 1,
              child: IntrinsicWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: _barHeight + _barGap),
                    Text(
                      _section.label,
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: style,
                    ),
                    const SizedBox(height: _barGap),
                    if (_isActive)
                      const DecoratedBox(
                        key: Key('nav_link_active_bar'),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.all(
                            Radius.circular(_barHeight),
                          ),
                        ),
                        child: SizedBox(height: _barHeight),
                      )
                    else
                      const SizedBox(height: _barHeight),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
