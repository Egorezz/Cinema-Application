import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/l10n/subscription_strings.dart';
import 'package:cinema_app/features/subscriptions/domain/failures/subscription_failure.dart';

extension SubscriptionFailureMessage on SubscriptionFailure {
  String get message => switch (this) {
    SubscriptionNetworkFailure() => AppStrings.offlineMessage,
    SubscriptionUnavailableFailure() => SubscriptionStrings.unavailable,
    SubscriptionUnknownFailure() => SubscriptionStrings.saveFailed,
  };
}
