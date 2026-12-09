import 'dart:async';

import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/return_path.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_cubit.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_validators.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    final cubit = context.read<LoginCubit>()..clearFailure();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(cubit.submit(email: _email.text, password: _password.text));
  }

  String? _returnTo(BuildContext context) =>
      GoRouterState.of(context).uri.queryParameters[AppRoutes.returnToParam];

  void _onStateChanged(BuildContext context, LoginState state) {
    if (state.status != AuthFormStatus.success) return;
    TextInput.finishAutofillContext();
    context.go(safeReturnPath(_returnTo(context)) ?? AppRoutes.home);
  }

  void _toRegister(BuildContext context) {
    final from = _returnTo(context);
    context.go(
      Uri(
        path: AppRoutes.register,
        queryParameters: from == null ? null : {AppRoutes.returnToParam: from},
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LoginCubit(context.read<AuthRepository>()),
      child: BlocConsumer<LoginCubit, LoginState>(
        listener: _onStateChanged,
        builder: (context, state) {
          final submitting = state.status == AuthFormStatus.submitting;
          final failure = state.failure;
          final theme = Theme.of(context);
          return AuthFormLayout(
            key: const Key('login_page'),
            title: AuthStrings.loginTitle,
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      key: const Key('login_email'),
                      controller: _email,
                      enabled: !submitting,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      validator: AuthValidators.email,
                      decoration: const InputDecoration(
                        labelText: AuthStrings.emailLabel,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.m),
                    PasswordField(
                      key: const Key('login_password'),
                      controller: _password,
                      label: AuthStrings.passwordLabel,
                      validator: AuthValidators.loginPassword,
                      autofillHint: AutofillHints.password,
                      enabled: !submitting,
                      textInputAction: TextInputAction.done,
                      onSubmitted: () => _submit(context),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AppButton.text(
                        key: const Key('login_forgot_password'),
                        label: AuthStrings.forgotPasswordLink,
                        onPressed: () => context.go(
                          withReturnTo(
                            AppRoutes.forgotPassword,
                            _returnTo(context),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.m),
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
                      key: const Key('login_submit'),
                      label: AuthStrings.loginButton,
                      isLoading: submitting,
                      expand: true,
                      onPressed: () => _submit(context),
                    ),
                    const SizedBox(height: AppSpacing.m),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(AuthStrings.noAccount),
                        AppButton.text(
                          key: const Key('login_to_register'),
                          label: AuthStrings.toRegister,
                          onPressed: () => _toRegister(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
