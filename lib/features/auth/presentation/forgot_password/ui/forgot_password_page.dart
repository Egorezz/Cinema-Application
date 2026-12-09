import 'dart:async';

import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_return_navigation.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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

  void _submit(BuildContext context) {
    final cubit = context.read<ForgotPasswordCubit>()..clearFailure();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(cubit.submit(email: _email.text, returnTo: context.authReturnTo));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ForgotPasswordCubit(context.read<AuthRepository>()),
      child: BlocBuilder<ForgotPasswordCubit, ForgotPasswordState>(
        builder: (context, state) {
          final submitting = state.status == AuthFormStatus.submitting;
          final failure = state.failure;
          return AuthFormLayout(
            key: const Key('forgot_password_page'),
            title: AuthStrings.forgotPasswordTitle,
            child: state.status == AuthFormStatus.success
                ? CheckEmailView(
                    key: const Key('forgot_password_check_email'),
                    body: AuthStrings.resetEmailSentBody(_email.text.trim()),
                  )
                : Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          AuthStrings.forgotPasswordHint,
                          style: Theme.of(context).textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.l),
                        EmailField(
                          key: const Key('forgot_password_email'),
                          controller: _email,
                          enabled: !submitting,
                          textInputAction: TextInputAction.done,
                          onSubmitted: () => _submit(context),
                        ),
                        const SizedBox(height: AppSpacing.l),
                        if (failure != null) AuthFormError(failure),
                        AppButton.primary(
                          key: const Key('forgot_password_submit'),
                          label: AuthStrings.sendResetLinkButton,
                          isLoading: submitting,
                          expand: true,
                          onPressed: () => _submit(context),
                        ),
                        const SizedBox(height: AppSpacing.m),
                        AuthSwitchLink(
                          prompt: AuthStrings.rememberedPassword,
                          label: AuthStrings.toLogin,
                          linkKey: const Key('forgot_password_to_login'),
                          onPressed: () =>
                              context.goWithAuthReturnTo(AppRoutes.login),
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
