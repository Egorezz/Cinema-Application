import 'package:cinema_app/core/errors/failure.dart';
import 'package:cinema_app/core/errors/network_failure.dart';

sealed class SubscriptionFailure extends Failure {
  const SubscriptionFailure();
}

final class SubscriptionNetworkFailure extends SubscriptionFailure
    implements NetworkFailure {
  const SubscriptionNetworkFailure();
}

final class SubscriptionUnavailableFailure extends SubscriptionFailure {
  const SubscriptionUnavailableFailure();
}

final class SubscriptionUnknownFailure extends SubscriptionFailure {
  const SubscriptionUnknownFailure();
}
