import 'dart:async';
import 'dart:developer';

import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class AuthHeaderAction extends StatelessWidget {
  const AuthHeaderAction({super.key});

  static const double _maxEmailWidth = 240;

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthCubit, AuthUser?>(
      (cubit) => cubit.state.user,
    );
    if (user == null) {
      return AppButton.text(
        key: const Key('header_login'),
        label: AuthStrings.loginButton,
        onPressed: () => context.go(AppRoutes.login),
      );
    }
    final email = user.email;
    return Row(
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
          onPressed: () => unawaited(_signOut(context.read<AuthCubit>())),
        ),
      ],
    );
  }

  static Future<void> _signOut(AuthCubit cubit) async {
    try {
      await cubit.signOut();
    } on Object catch (error, stackTrace) {
      log(
        'sign out failed',
        name: 'auth',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
