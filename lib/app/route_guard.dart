import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/router/return_path.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_session.dart';

class RouteGuard {
  const RouteGuard(this._getCurrentSession);

  final GetCurrentSession _getCurrentSession;

  String? holdRecovery(Uri location) {
    if (!_getCurrentSession().recoveringPassword) return null;
    if (location.path == AppRoutes.resetPassword) return null;
    return AppRoutes.resetPassword;
  }

  String? requireSignIn(Uri location) {
    if (_getCurrentSession().isSignedIn) return null;
    return _loginFor(location);
  }

  String? requireAdmin(Uri location) {
    final session = _getCurrentSession();
    if (!session.isSignedIn) return _loginFor(location);
    return session.access.canOpenAdmin ? null : AppRoutes.home;
  }

  String? leaveAuthPage(Uri location) {
    if (!_getCurrentSession().isSignedIn) return null;
    return location.queryParameters[AppRoutes.returnToParam].safeReturnPath ??
        AppRoutes.home;
  }

  String _loginFor(Uri location) => Uri(
    path: AppRoutes.login,
    queryParameters: {AppRoutes.returnToParam: location.toString()},
  ).toString();
}
