import 'package:cinema_app/features/subscriptions/domain/repositories/subscription_repository.dart';

class UnsubscribeFromSeries {
  const UnsubscribeFromSeries({required this._repository});

  final SubscriptionRepository _repository;

  Future<void> call(int titleId) => _repository.unsubscribe(titleId);
}
