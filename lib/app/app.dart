import 'dart:async';

import 'package:cinema_app/app/app_router.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/stream_listenable.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

class CinemaApp extends StatefulWidget {
  const CinemaApp({
    required this._locator,
    super.key,
    this._initialLocation = AppRoutes.home,
  });

  final GetIt _locator;
  final String _initialLocation;

  @override
  State<CinemaApp> createState() => _CinemaAppState();
}

class _CinemaAppState extends State<CinemaApp> {
  late final AuthCubit _authCubit;
  late final StreamListenable _authListenable;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final locator = widget._locator;
    _authCubit = locator<AuthCubit>();
    _authListenable = StreamListenable(_authCubit.stream);
    _router = AppRouter(locator).build(
      authCubit: _authCubit,
      refreshListenable: _authListenable,
      initialLocation: widget._initialLocation,
    );
  }

  void _onRecoveryStarted(BuildContext context, AuthState state) {
    final path = _router.routerDelegate.currentConfiguration.uri.path;
    if (path == AppRoutes.resetPassword) return;
    _router.go(AppRoutes.resetPassword);
  }

  @override
  void dispose() {
    _router.dispose();
    _authListenable.dispose();
    unawaited(_authCubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthCubit>.value(
      value: _authCubit,
      child: BlocListener<AuthCubit, AuthState>(
        listenWhen: (previous, current) =>
            !previous.recoveringPassword && current.recoveringPassword,
        listener: _onRecoveryStarted,
        child: MaterialApp.router(
          title: AppStrings.appTitle,
          theme: AppTheme.light(),
          themeMode: ThemeMode.light,
          routerConfig: _router,
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
  }
}
