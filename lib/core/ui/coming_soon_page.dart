import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({required this._title, this._detail, super.key});

  final String _title;
  final String? _detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: ContentContainer(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _title,
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              if (_detail != null) ...[
                const SizedBox(height: AppSpacing.s),
                Text(
                  _detail,
                  style: textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: AppSpacing.m),
              Text(
                AppStrings.comingSoon,
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.l),
              AppButton.primary(
                label: AppStrings.toHome,
                onPressed: () => context.go(AppRoutes.home),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
