import 'package:cinema_app/core/errors/failure.dart';
import 'package:cinema_app/core/errors/network_failure.dart';
import 'package:cinema_app/core/l10n/auth_strings.dart';

sealed class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

final class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure() : super(AuthStrings.invalidCredentials);
}

final class EmailNotConfirmedFailure extends AuthFailure {
  const EmailNotConfirmedFailure() : super(AuthStrings.emailNotConfirmed);
}

final class UserAlreadyExistsFailure extends AuthFailure {
  const UserAlreadyExistsFailure() : super(AuthStrings.userAlreadyExists);
}

final class WeakPasswordFailure extends AuthFailure {
  const WeakPasswordFailure() : super(AuthStrings.weakPassword);
}

final class SamePasswordFailure extends AuthFailure {
  const SamePasswordFailure() : super(AuthStrings.samePassword);
}

final class RateLimitedFailure extends AuthFailure {
  const RateLimitedFailure() : super(AuthStrings.rateLimited);
}

final class AuthNetworkFailure extends AuthFailure implements NetworkFailure {
  const AuthNetworkFailure() : super(AuthStrings.network);
}

final class UnknownAuthFailure extends AuthFailure {
  const UnknownAuthFailure() : super(AuthStrings.unknown);
}
