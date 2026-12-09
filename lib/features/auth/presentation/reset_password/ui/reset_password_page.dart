import 'dart:async';

import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_state.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/ui/widgets/widgets.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ResetPasswordPage extends StatelessWidget {
  const ResetPasswordPage({super.key});

  void _onStateChanged(BuildContext context, ResetPasswordState state) {
    if (state.status != AuthFormStatus.success) return;
    TextInput.finishAutofillContext();
    context.read<AuthCubit>().finishPasswordRecovery();
  }

  @override
  Widget build(BuildContext context) {
    final recovering = context.select<AuthCubit, bool>(
      (cubit) => cubit.state.recoveringPassword,
    );
    return BlocProvider(
      create: (context) => ResetPasswordCubit(context.read<AuthRepository>()),
      child: BlocConsumer<ResetPasswordCubit, ResetPasswordState>(
        listener: _onStateChanged,
        builder: (context, state) {
          final submitting = state.status == AuthFormStatus.submitting;
          final Widget child;
          if (state.status == AuthFormStatus.success) {
            child = const PasswordChangedView(key: Key('reset_password_done'));
          } else if (!recovering && !submitting) {
            child = const ResetLinkInvalidView(
              key: Key('reset_password_invalid'),
            );
          } else {
            child = ResetPasswordForm(
              submitting: submitting,
              failure: state.failure,
              onSubmitAttempt: context.read<ResetPasswordCubit>().clearFailure,
              onSubmit: (password) => unawaited(
                context.read<ResetPasswordCubit>().submit(password: password),
              ),
            );
          }
          return AuthFormLayout(
            key: const Key('reset_password_page'),
            title: AuthStrings.resetPasswordTitle,
            child: child,
          );
        },
      ),
    );
  }
}
