import 'package:cinema_app/features/subscriptions/domain/repositories/subscription_repository.dart';

class SubscribeToSeries {
  const SubscribeToSeries({required this._repository});

  final SubscriptionRepository _repository;

  Future<void> call(int titleId) => _repository.subscribe(titleId);
}
