import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/return_path.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

extension AuthReturnNavigation on BuildContext {
  String? get authReturnTo => safeReturnPath(
    GoRouterState.of(this).uri.queryParameters[AppRoutes.returnToParam],
  );

  void goWithAuthReturnTo(String path) =>
      GoRouter.of(this).go(withReturnTo(path, authReturnTo));

  void goToAuthReturnOrHome() =>
      GoRouter.of(this).go(authReturnTo ?? AppRoutes.home);
}
