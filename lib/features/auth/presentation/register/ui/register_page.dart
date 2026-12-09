import 'dart:async';

import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_cubit.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_return_navigation.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_validators.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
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
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    final cubit = context.read<RegisterCubit>()..clearFailure();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(cubit.submit(email: _email.text, password: _password.text));
  }

  void _onStateChanged(BuildContext context, RegisterState state) {
    if (state.status != AuthFormStatus.success) return;
    TextInput.finishAutofillContext();
    if (state.outcome == SignUpOutcome.signedIn) {
      context.goToAuthReturnOrHome();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => RegisterCubit(context.read<AuthRepository>()),
      child: BlocConsumer<RegisterCubit, RegisterState>(
        listener: _onStateChanged,
        builder: (context, state) {
          final email = state.email;
          final submitting = state.status == AuthFormStatus.submitting;
          final failure = state.failure;
          final alreadyExists = failure is UserAlreadyExistsFailure;
          final weakPassword = failure is WeakPasswordFailure;
          final formFailure = alreadyExists || weakPassword ? null : failure;
          return AuthFormLayout(
            key: const Key('register_page'),
            title: AuthStrings.registerTitle,
            child:
                state.outcome == SignUpOutcome.confirmationRequired &&
                    email != null
                ? CheckEmailView(
                    key: const Key('register_check_email'),
                    body: AuthStrings.checkEmailBody(email),
                  )
                : Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        EmailField(
                          key: const Key('register_email'),
                          controller: _email,
                          enabled: !submitting,
                          errorText: alreadyExists ? failure.message : null,
                        ),
                        if (alreadyExists)
                          Wrap(
                            children: [
                              AppButton.text(
                                key: const Key('register_existing_login'),
                                label: AuthStrings.toLogin,
                                onPressed: () =>
                                    context.goWithAuthReturnTo(AppRoutes.login),
                              ),
                              AppButton.text(
                                key: const Key(
                                  'register_existing_forgot_password',
                                ),
                                label: AuthStrings.forgotPasswordLink,
                                onPressed: () => context.goWithAuthReturnTo(
                                  AppRoutes.forgotPassword,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: AppSpacing.m),
                        PasswordField(
                          key: const Key('register_password'),
                          controller: _password,
                          label: AuthStrings.passwordLabel,
                          validator: AuthValidators.newPassword,
                          enabled: !submitting,
                          errorText: weakPassword ? failure.message : null,
                        ),
                        const SizedBox(height: AppSpacing.m),
                        PasswordField(
                          key: const Key('register_confirm'),
                          formFieldKey: _confirmFieldKey,
                          controller: _confirm,
                          label: AuthStrings.confirmPasswordLabel,
                          validator: AuthValidators.confirmPassword(
                            () => _password.text,
                          ),
                          enabled: !submitting,
                          textInputAction: TextInputAction.done,
                          onSubmitted: () => _submit(context),
                        ),
                        const SizedBox(height: AppSpacing.l),
                        if (formFailure != null) AuthFormError(formFailure),
                        AppButton.primary(
                          key: const Key('register_submit'),
                          label: AuthStrings.registerButton,
                          isLoading: submitting,
                          expand: true,
                          onPressed: () => _submit(context),
                        ),
                        const SizedBox(height: AppSpacing.m),
                        AuthSwitchLink(
                          prompt: AuthStrings.haveAccount,
                          label: AuthStrings.toLogin,
                          linkKey: const Key('register_to_login'),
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
