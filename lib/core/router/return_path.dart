import 'package:cinema_app/core/router/app_routes.dart';

const Set<String> _authFlowPaths = {
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.forgotPassword,
  AppRoutes.resetPassword,
};

String? safeReturnPath(String? from) {
  if (from == null || from.isEmpty) return null;
  if (!from.startsWith('/')) return null;
  if (from.startsWith('//') || from.startsWith(r'/\')) return null;
  final uri = Uri.tryParse(from);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  if (_authFlowPaths.contains(uri.path)) return null;
  return from;
}

String withReturnTo(String path, String? from) {
  final returnTo = safeReturnPath(from);
  return Uri(
    path: path,
    queryParameters: returnTo == null
        ? null
        : {AppRoutes.returnToParam: returnTo},
  ).toString();
}
