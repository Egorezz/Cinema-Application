import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_failure_message.dart';
import 'package:material_ui/material_ui.dart';

class AuthFormError extends StatelessWidget {
  const AuthFormError(this._failure, {super.key});

  final AuthFailure _failure;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _failure.message,
          key: const Key('auth_form_error'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.m),
      ],
    );
  }
}
