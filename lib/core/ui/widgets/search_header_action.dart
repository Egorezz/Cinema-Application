import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class SearchHeaderAction extends StatelessWidget {
  const SearchHeaderAction({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('header_search'),
      tooltip: AppStrings.searchTitle,
      color: AppColors.onHeader,
      onPressed: () => context.go(AppRoutes.search),
      icon: const Icon(Icons.search),
    );
  }
}
