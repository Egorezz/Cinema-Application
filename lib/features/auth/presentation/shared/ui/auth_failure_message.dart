import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';

extension AuthFailureMessage on AuthFailure {
  String get message => switch (this) {
    InvalidCredentialsFailure() => AuthStrings.invalidCredentials,
    EmailNotConfirmedFailure() => AuthStrings.emailNotConfirmed,
    UserAlreadyExistsFailure() => AuthStrings.userAlreadyExists,
    WeakPasswordFailure() => AuthStrings.weakPassword,
    SamePasswordFailure() => AuthStrings.samePassword,
    RateLimitedFailure() => AuthStrings.rateLimited,
    AuthNetworkFailure() => AuthStrings.network,
    UnknownAuthFailure() => AuthStrings.unknown,
  };
}
