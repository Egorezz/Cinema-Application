import 'package:cinema_app/features/subscriptions/domain/failures/subscription_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class SubscriptionFailureMapper {
  const SubscriptionFailureMapper();

  static const _foreignKeyViolation = '23503';

  SubscriptionFailure fromRequestError(Object error) => switch (error) {
    sb.PostgrestException(code: _foreignKeyViolation) =>
      const SubscriptionUnavailableFailure(),
    sb.PostgrestException() ||
    Error() ||
    FormatException() => const SubscriptionUnknownFailure(),
    _ => const SubscriptionNetworkFailure(),
  };
}
