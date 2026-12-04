import 'dart:developer';

import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/return_path.dart';

Future<String?> guardRedirect({
  required Uri location,
  required bool isSignedIn,
  required Future<bool> Function() isAdmin,
}) async {
  final path = location.path;
  final adminPath = _isAdminPath(path);

  if (!isSignedIn && (adminPath || _isAuthOnlyPath(path))) {
    return Uri(
      path: AppRoutes.login,
      queryParameters: {AppRoutes.returnToParam: location.toString()},
    ).toString();
  }

  if (adminPath && isSignedIn) {
    try {
      return await isAdmin() ? null : AppRoutes.home;
    } on Object catch (error, stackTrace) {
      log(
        'is_admin check failed',
        name: 'router',
        error: error,
        stackTrace: stackTrace,
      );
      return AppRoutes.home;
    }
  }

  if (isSignedIn && (path == AppRoutes.login || path == AppRoutes.register)) {
    return safeReturnPath(location.queryParameters[AppRoutes.returnToParam]) ??
        AppRoutes.home;
  }

  return null;
}

bool _isAdminPath(String path) =>
    path == AppRoutes.admin || path.startsWith('${AppRoutes.admin}/');

bool _isAuthOnlyPath(String path) =>
    path.startsWith('/watch/') ||
    path == AppRoutes.subscriptions ||
    path == AppRoutes.profile;
