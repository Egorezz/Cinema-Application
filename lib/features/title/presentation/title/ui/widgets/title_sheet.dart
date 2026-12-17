import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

class TitleSheet extends StatelessWidget {
  const TitleSheet({super.key, this._child});

  static const double overlap = AppSpacing.l;

  final Widget? _child;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -overlap),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(overlap),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: overlap),
          child: _child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
