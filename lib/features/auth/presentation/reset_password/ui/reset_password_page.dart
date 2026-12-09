import 'dart:async';

import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/return_path.dart';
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
import 'package:go_router/go_router.dart';

class ResetPasswordPage extends StatelessWidget {
  const ResetPasswordPage({super.key});

  void _onStateChanged(BuildContext context, ResetPasswordState state) {
    if (state.status != AuthFormStatus.success) return;
    TextInput.finishAutofillContext();
    context.read<AuthCubit>().finishPasswordRecovery();
  }

  @override
  Widget build(BuildContext context) {
    final returnTo = safeReturnPath(
      GoRouterState.of(context).uri.queryParameters[AppRoutes.returnToParam],
    );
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
            child = PasswordChangedView(
              key: const Key('reset_password_done'),
              returnTo: returnTo,
            );
          } else if (!recovering && !submitting) {
            child = ResetLinkInvalidView(
              returnTo: returnTo,
              key: const Key('reset_password_invalid'),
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
