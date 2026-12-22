import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_section.dart';
import 'package:cinema_app/core/ui/widgets/app_section_link.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AppSectionLinks extends StatelessWidget {
  const AppSectionLinks({super.key});

  @override
  Widget build(BuildContext context) {
    final active = AppSection.fromUri(GoRouterState.of(context).uri);
    return Semantics(
      container: true,
      label: AppStrings.sectionsLabel,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final section in AppSection.values)
            AppSectionLink(section: section, isActive: section == active),
        ],
      ),
    );
  }
}
