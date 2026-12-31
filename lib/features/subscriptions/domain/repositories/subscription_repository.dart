abstract interface class SubscriptionRepository {
  Future<bool> isSubscribed(int titleId);

  Future<void> subscribe(int titleId);

  Future<void> unsubscribe(int titleId);
}
