import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_validators.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/widgets.dart';
import 'package:flutter/material.dart';

class ResetPasswordForm extends StatefulWidget {
  const ResetPasswordForm({
    required this._onSubmit,
    required this._onSubmitAttempt,
    super.key,
    this._submitting = false,
    this._failure,
  });

  final ValueChanged<String> _onSubmit;
  final VoidCallback _onSubmitAttempt;
  final bool _submitting;
  final AuthFailure? _failure;

  @override
  State<ResetPasswordForm> createState() => _ResetPasswordFormState();
}

class _ResetPasswordFormState extends State<ResetPasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _confirmFieldKey = GlobalKey<FormFieldState<String>>();

  @override
  void initState() {
    super.initState();
    _password.addListener(_revalidateConfirm);
  }

  void _revalidateConfirm() {
    final confirm = _confirmFieldKey.currentState;
    if (confirm != null && confirm.hasError) confirm.validate();
  }

  @override
  void dispose() {
    _password.removeListener(_revalidateConfirm);
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    widget._onSubmitAttempt();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget._onSubmit(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    final failure = widget._failure;
    final fieldFailure =
        failure is WeakPasswordFailure || failure is SamePasswordFailure;
    final formFailure = fieldFailure ? null : failure;
    final submitting = widget._submitting;
    final theme = Theme.of(context);
    return AutofillGroup(
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PasswordField(
              key: const Key('reset_password_new'),
              controller: _password,
              label: AuthStrings.newPasswordLabel,
              validator: AuthValidators.newPassword,
              autofillHint: AutofillHints.newPassword,
              enabled: !submitting,
              errorText: fieldFailure ? failure?.message : null,
            ),
            const SizedBox(height: AppSpacing.m),
            PasswordField(
              key: const Key('reset_password_confirm'),
              formFieldKey: _confirmFieldKey,
              controller: _confirm,
              label: AuthStrings.confirmPasswordLabel,
              validator: AuthValidators.confirmPassword(() => _password.text),
              enabled: !submitting,
              textInputAction: TextInputAction.done,
              onSubmitted: _submit,
            ),
            const SizedBox(height: AppSpacing.l),
            if (formFailure != null) ...[
              Text(
                formFailure.message,
                key: const Key('auth_form_error'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.m),
            ],
            AppButton.primary(
              key: const Key('reset_password_submit'),
              label: AuthStrings.savePasswordButton,
              isLoading: submitting,
              expand: true,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
