import 'dart:async';

import 'package:cinema_app/app/app_router.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/stream_listenable.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_session.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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
  late final StreamListenable _sessionListenable;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final locator = widget._locator;
    _authCubit = locator<AuthCubit>();
    _sessionListenable = StreamListenable(locator<WatchSession>()())
      ..addListener(_refreshRouterReplacingEntry);
    _router = AppRouter(locator)
        .build(initialLocation: widget._initialLocation);
  }

  void _refreshRouterReplacingEntry() {
    final context = _router.routerDelegate.navigatorKey.currentContext;
    if (context == null) {
      _router.refresh();
    } else {
      Router.neglect(context, _router.refresh);
    }
  }

  @override
  void dispose() {
    _sessionListenable.removeListener(_refreshRouterReplacingEntry);
    _router.dispose();
    _sessionListenable.dispose();
    unawaited(_authCubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthCubit>.value(
      value: _authCubit,
      child: MaterialApp.router(
        title: AppStrings.appTitle,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light,
        routerConfig: _router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
