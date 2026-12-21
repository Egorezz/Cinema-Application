import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/return_path.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

extension AuthReturnNavigation on BuildContext {
  String? get authReturnTo =>
      GoRouterState.of(this)
          .uri
          .queryParameters[AppRoutes.returnToParam]
          .safeReturnPath;

  void goWithAuthReturnTo(String path) => Router.neglect(
    this,
    () => GoRouter.of(this).go(path.withReturnTo(authReturnTo)),
  );
}
