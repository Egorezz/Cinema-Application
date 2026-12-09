import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/return_path.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ResetLinkInvalidView extends StatelessWidget {
  const ResetLinkInvalidView({super.key, this._returnTo});

  final String? _returnTo;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AuthStrings.resetLinkInvalid,
          style: Theme.of(context).textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.l),
        AppButton.primary(
          key: const Key('reset_password_request_new_link'),
          label: AuthStrings.requestNewLink,
          expand: true,
          onPressed: () =>
              context.go(withReturnTo(AppRoutes.forgotPassword, _returnTo)),
        ),
      ],
    );
  }
}
