import 'package:cinema_app/core/errors/failure.dart';
import 'package:cinema_app/core/errors/network_failure.dart';

sealed class TitleFailure extends Failure {
  const TitleFailure();
}

final class TitleNetworkFailure extends TitleFailure implements NetworkFailure {
  const TitleNetworkFailure();
}

final class TitleUnknownFailure extends TitleFailure {
  const TitleUnknownFailure();
}
