import 'package:cinema_app/core/router/app_routes.dart';

String? safeReturnPath(String? from) {
  if (from == null || from.isEmpty) return null;
  if (!from.startsWith('/')) return null;
  if (from.startsWith('//') || from.startsWith(r'/\')) return null;
  final uri = Uri.tryParse(from);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  if (uri.path == AppRoutes.login || uri.path == AppRoutes.register) {
    return null;
  }
  return from;
}
