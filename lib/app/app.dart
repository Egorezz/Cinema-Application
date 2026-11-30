import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/app/router.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/ui/theme/app_theme.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class CinemaApp extends StatefulWidget {
  const CinemaApp({required this._dependencies, super.key, this._router});

  final AppDependencies _dependencies;

  /// Injectable for tests. An injected router is owned by the caller.
  final GoRouter? _router;

  @override
  State<CinemaApp> createState() => _CinemaAppState();
}

class _CinemaAppState extends State<CinemaApp> {
  late final GoRouter _router;
  late final bool _ownsRouter;

  @override
  void initState() {
    super.initState();
    _ownsRouter = widget._router == null;
    _router = widget._router ?? createRouter();
  }

  @override
  void didUpdateWidget(CinemaApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    assert(
      identical(oldWidget._router, widget._router),
      'CinemaApp.router must not change after the first build.',
    );
  }

  @override
  void dispose() {
    if (_ownsRouter) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<AuthRepository>.value(
      value: widget._dependencies.authRepository,
      child: BlocProvider(
        create: (context) => AuthCubit(context.read<AuthRepository>()),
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
