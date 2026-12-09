import 'dart:async';

import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/return_path.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_validators.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  String? _returnTo(BuildContext context) => safeReturnPath(
    GoRouterState.of(context).uri.queryParameters[AppRoutes.returnToParam],
  );

  void _submit(BuildContext context) {
    final cubit = context.read<ForgotPasswordCubit>()..clearFailure();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(cubit.submit(email: _email.text, returnTo: _returnTo(context)));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ForgotPasswordCubit(context.read<AuthRepository>()),
      child: BlocBuilder<ForgotPasswordCubit, ForgotPasswordState>(
        builder: (context, state) {
          if (state.status == AuthFormStatus.success) {
            return AuthFormLayout(
              key: const Key('forgot_password_page'),
              title: AuthStrings.forgotPasswordTitle,
              child: CheckEmailView(
                key: const Key('forgot_password_check_email'),
                body: AuthStrings.resetEmailSentBody(_email.text.trim()),
              ),
            );
          }
          final submitting = state.status == AuthFormStatus.submitting;
          final failure = state.failure;
          final theme = Theme.of(context);
          return AuthFormLayout(
            key: const Key('forgot_password_page'),
            title: AuthStrings.forgotPasswordTitle,
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteractionIfError,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AuthStrings.forgotPasswordHint,
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.l),
                  TextFormField(
                    key: const Key('forgot_password_email'),
                    controller: _email,
                    enabled: !submitting,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.done,
                    validator: AuthValidators.email,
                    onFieldSubmitted: (_) => _submit(context),
                    decoration: const InputDecoration(
                      labelText: AuthStrings.emailLabel,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.l),
                  if (failure != null) ...[
                    Text(
                      failure.message,
                      key: const Key('auth_form_error'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.m),
                  ],
                  AppButton.primary(
                    key: const Key('forgot_password_submit'),
                    label: AuthStrings.sendResetLinkButton,
                    isLoading: submitting,
                    expand: true,
                    onPressed: () => _submit(context),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(AuthStrings.rememberedPassword),
                      AppButton.text(
                        key: const Key('forgot_password_to_login'),
                        label: AuthStrings.toLogin,
                        onPressed: () => context.go(
                          withReturnTo(AppRoutes.login, _returnTo(context)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
