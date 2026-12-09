import 'dart:async';

import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/app/router.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/stream_listenable.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class CinemaApp extends StatefulWidget {
  const CinemaApp({
    required this._dependencies,
    super.key,
    this._initialLocation = AppRoutes.home,
  });

  final AppDependencies _dependencies;
  final String _initialLocation;

  @override
  State<CinemaApp> createState() => _CinemaAppState();
}

class _CinemaAppState extends State<CinemaApp> {
  late final AuthCubit _authCubit;
  late final StreamListenable _authListenable;
  late final GoRouter _router;
  late final StreamSubscription<AuthState> _recoverySubscription;
  bool _recoveringPassword = false;

  @override
  void initState() {
    super.initState();
    final dependencies = widget._dependencies;
    _authCubit = AuthCubit(dependencies.authRepository);
    _authListenable = StreamListenable(_authCubit.stream);
    _router = createRouter(
      authCubit: _authCubit,
      refreshListenable: _authListenable,
      adminAccess: dependencies.adminAccessRepository,
      initialLocation: widget._initialLocation,
    );
    _recoveringPassword = _authCubit.state.recoveringPassword;
    _recoverySubscription = _authCubit.stream.listen(_onAuthState);
  }

  void _onAuthState(AuthState state) {
    final started = state.recoveringPassword && !_recoveringPassword;
    _recoveringPassword = state.recoveringPassword;
    if (!started) return;
    final path = _router.routerDelegate.currentConfiguration.uri.path;
    if (path == AppRoutes.resetPassword) return;
    _router.go(AppRoutes.resetPassword);
  }

  @override
  void dispose() {
    unawaited(_recoverySubscription.cancel());
    _router.dispose();
    _authListenable.dispose();
    unawaited(_authCubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<AuthRepository>.value(
      value: widget._dependencies.authRepository,
      child: BlocProvider<AuthCubit>.value(
        value: _authCubit,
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
