import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

AuthFailure mapAuthError(Object error) {
  if (error is AuthFailure) return error;
  if (error is! sb.AuthException) return const UnknownAuthFailure();
  if (error is sb.AuthRetryableFetchException) {
    return const AuthNetworkFailure();
  }
  if (error is sb.AuthWeakPasswordException) {
    return const WeakPasswordFailure();
  }

  switch (error.code) {
    case 'invalid_credentials':
      return const InvalidCredentialsFailure();
    case 'email_not_confirmed':
      return const EmailNotConfirmedFailure();
    case 'user_already_exists' || 'email_exists':
      return const UserAlreadyExistsFailure();
    case 'weak_password':
      return const WeakPasswordFailure();
    case 'same_password':
      return const SamePasswordFailure();
    case 'over_request_rate_limit' || 'over_email_send_rate_limit':
      return const RateLimitedFailure();
  }

  if (error.statusCode == '429') return const RateLimitedFailure();
  if (error.code == null &&
      error.statusCode == '400' &&
      error.message == 'Invalid login credentials') {
    return const InvalidCredentialsFailure();
  }
  return const UnknownAuthFailure();
}
