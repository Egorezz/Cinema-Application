import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/app_logo.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class HomeLogoLink extends StatelessWidget {
  const HomeLogoLink({super.key});

  void _goHome(BuildContext context) => context.go(AppRoutes.home);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: AppStrings.appTitle,
      excludeSemantics: true,
      onTap: () => _goHome(context),
      child: InkWell(
        key: const Key('home_logo_link'),
        borderRadius: BorderRadius.circular(AppSpacing.radiusS),
        onTap: () => _goHome(context),
        child: const AppLogo(),
      ),
    );
  }
}
