import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

extension AuthExceptionFailure on sb.AuthException {
  AuthFailure toFailure() {
    if (this is sb.AuthRetryableFetchException) {
      return const AuthNetworkFailure();
    }
    if (this is sb.AuthWeakPasswordException) {
      return const WeakPasswordFailure();
    }
    return switch (code) {
      'invalid_credentials' => const InvalidCredentialsFailure(),
      'email_not_confirmed' => const EmailNotConfirmedFailure(),
      'user_already_exists' ||
      'email_exists' => const UserAlreadyExistsFailure(),
      'weak_password' => const WeakPasswordFailure(),
      'same_password' => const SamePasswordFailure(),
      'over_request_rate_limit' ||
      'over_email_send_rate_limit' => const RateLimitedFailure(),
      _ => const UnknownAuthFailure(),
    };
  }
}
