import 'dart:async';

import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_state.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/ui/widgets/widgets.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/recovery_exit.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  @override
  void initState() {
    super.initState();
    if (context.read<AuthCubit>().state.recoveryExit == RecoveryExit.none) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<AuthCubit>().state;
      if (state.recoveryExit == RecoveryExit.none) return;
      _onRecoveryExit(context, state);
    });
  }

  void _onStateChanged(BuildContext context, ResetPasswordState state) {
    if (state.status != AuthFormStatus.success) return;
    TextInput.finishAutofillContext();
    context.read<AuthCubit>().finishPasswordRecovery();
  }

  static bool _exitChanged(AuthState previous, AuthState current) =>
      previous.recoveryExit != current.recoveryExit &&
      current.recoveryExit != RecoveryExit.none;

  void _onRecoveryExit(BuildContext context, AuthState state) {
    if (state.recoveryExit == RecoveryExit.movedAway) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AuthStrings.recoveryMovedAway)),
      );
    }
    context.read<AuthCubit>().acknowledgeRecoveryExit();
    GoRouter.of(context).go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final recovering = context.select<AuthCubit, bool>(
      (cubit) => cubit.state.recoveringPassword,
    );
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: _exitChanged,
      listener: _onRecoveryExit,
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
              onCancel: () =>
                  unawaited(context.read<AuthCubit>().cancelPasswordRecovery()),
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
