import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

class PlayerSeasonChip extends StatefulWidget {
  const PlayerSeasonChip({
    required this._label,
    required this._isSelected,
    required this._onTap,
    super.key,
  });

  final String _label;
  final bool _isSelected;
  final VoidCallback _onTap;

  @override
  State<PlayerSeasonChip> createState() => _PlayerSeasonChipState();
}

class _PlayerSeasonChipState extends State<PlayerSeasonChip> {
  static const _transition = Duration(milliseconds: 250);
  static const double _minHeight = 44;
  static const double _centered = 0.5;
  static const _radius = BorderRadius.all(Radius.circular(AppSpacing.radiusS));

  @override
  void initState() {
    super.initState();
    if (!widget._isSelected) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(context, alignment: _centered);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: widget._isSelected,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : _transition,
        decoration: BoxDecoration(
          color: widget._isSelected ? AppColors.primary : AppColors.header,
          border: Border.all(
            color: widget._isSelected ? AppColors.primary : AppColors.border,
          ),
          borderRadius: _radius,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget._onTap,
            borderRadius: _radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    widget._label,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: AppColors.onPlayer),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
