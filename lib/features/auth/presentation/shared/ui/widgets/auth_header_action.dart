import 'dart:async';

import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_failure_message.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AuthHeaderAction extends StatelessWidget {
  const AuthHeaderAction({super.key});

  static const double _maxEmailWidth = 240;

  void _showSignOutFailure(BuildContext context, AuthState state) {
    final failure = state.signOutFailure;
    if (failure == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failure.message)));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthCubit, AuthUser?>(
      (cubit) => cubit.state.user,
    );
    final email = user?.email;
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          current.signOutFailure != null &&
          previous.signOutFailure != current.signOutFailure,
      listener: _showSignOutFailure,
      child: user == null
          ? AppButton.text(
              key: const Key('header_login'),
              label: AuthStrings.loginButton,
              onPressed: () => context.go(AppRoutes.login),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (email != null && context.screenSize != ScreenSize.mobile)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _maxEmailWidth),
                    child: Text(
                      email,
                      key: const Key('header_email'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                const SizedBox(width: AppSpacing.s),
                AppButton.text(
                  key: const Key('header_logout'),
                  label: AuthStrings.logoutButton,
                  onPressed: () =>
                      unawaited(context.read<AuthCubit>().signOut()),
                ),
              ],
            ),
    );
  }
}
