import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';

extension AuthUserInitial on AuthUser {
  String get initial {
    final trimmed = email?.trim();
    if (trimmed == null || trimmed.isEmpty) return '?';
    return trimmed.substring(0, 1).toUpperCase();
  }
}
