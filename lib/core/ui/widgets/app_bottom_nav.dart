import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_section.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/widgets/app_bottom_nav_item.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key});

  static const double _height = 64;

  static Widget? forScreen(BuildContext context) =>
      context.screenSize == ScreenSize.mobile ? const AppBottomNav() : null;

  @override
  Widget build(BuildContext context) {
    final active = AppSection.fromUri(GoRouterState.of(context).uri);
    return Semantics(
      container: true,
      label: AppStrings.sectionsLabel,
      child: Material(
        key: const Key('bottom_nav'),
        color: AppColors.header,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: _height,
            child: Row(
              children: [
                for (final section in AppSection.values)
                  Expanded(
                    child: AppBottomNavItem(
                      section: section,
                      isActive: section == active,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
