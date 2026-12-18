import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

class TitleSheetEdge extends StatelessWidget {
  const TitleSheetEdge({super.key});

  static const double height = AppSpacing.l;
  static const double seamOverlap = 1;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height + seamOverlap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(height),
          ),
        ),
      ),
    );
  }
}
