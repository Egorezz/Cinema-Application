import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_return_navigation.dart';
import 'package:material_ui/material_ui.dart';

class PasswordChangedView extends StatelessWidget {
  const PasswordChangedView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AuthStrings.passwordChangedSignIn,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.l),
        AppButton.primary(
          key: const Key('reset_password_to_login'),
          label: AuthStrings.toLogin,
          expand: true,
          onPressed: () => context.goWithAuthReturnTo(AppRoutes.login),
        ),
      ],
    );
  }
}
