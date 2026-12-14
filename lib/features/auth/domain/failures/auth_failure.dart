import 'package:cinema_app/core/errors/failure.dart';
import 'package:cinema_app/core/errors/network_failure.dart';

sealed class AuthFailure extends Failure {
  const AuthFailure();
}

final class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure();
}

final class EmailNotConfirmedFailure extends AuthFailure {
  const EmailNotConfirmedFailure();
}

final class UserAlreadyExistsFailure extends AuthFailure {
  const UserAlreadyExistsFailure();
}

final class WeakPasswordFailure extends AuthFailure {
  const WeakPasswordFailure();
}

final class SamePasswordFailure extends AuthFailure {
  const SamePasswordFailure();
}

final class RateLimitedFailure extends AuthFailure {
  const RateLimitedFailure();
}

final class AuthNetworkFailure extends AuthFailure implements NetworkFailure {
  const AuthNetworkFailure();
}

final class UnknownAuthFailure extends AuthFailure {
  const UnknownAuthFailure();
}
