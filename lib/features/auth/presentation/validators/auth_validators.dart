import 'package:cinema_app/core/l10n/auth_strings.dart';

abstract final class AuthValidators {
  static const minPasswordLength = 6;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return AuthStrings.emailRequired;
    if (!_emailPattern.hasMatch(trimmed)) return AuthStrings.emailInvalid;
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return AuthStrings.passwordRequired;
    return null;
  }

  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return AuthStrings.passwordRequired;
    if (value.length < minPasswordLength) return AuthStrings.passwordTooShort;
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() password) {
    return (value) {
      if (value == null || value.isEmpty) {
        return AuthStrings.confirmPasswordRequired;
      }
      if (value != password()) return AuthStrings.passwordsDoNotMatch;
      return null;
    };
  }
}
