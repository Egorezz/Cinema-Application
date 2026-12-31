import 'package:cinema_app/features/subscriptions/domain/repositories/subscription_repository.dart';

class GetSubscriptionStatus {
  const GetSubscriptionStatus({required this._repository});

  final SubscriptionRepository _repository;

  Future<bool> call(int titleId) => _repository.isSubscribed(titleId);
}
