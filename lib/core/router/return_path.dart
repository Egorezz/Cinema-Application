import 'package:cinema_app/core/router/app_routes.dart';

const Set<String> _authFlowPaths = {
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.forgotPassword,
  AppRoutes.resetPassword,
};

extension SafeReturnPath on String? {
  String? get safeReturnPath {
    final from = this;
    if (from == null || from.isEmpty) return null;
    if (!from.startsWith('/')) return null;
    if (from.startsWith('//') || from.startsWith(r'/\')) return null;
    final uri = Uri.tryParse(from);
    if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
    if (_authFlowPaths.contains(uri.path)) return null;
    return from;
  }
}

extension ReturnToLink on String {
  String withReturnTo(String? from) {
    final returnTo = from.safeReturnPath;
    return Uri(
      path: this,
      queryParameters: returnTo == null
          ? null
          : {AppRoutes.returnToParam: returnTo},
    ).toString();
  }
}
