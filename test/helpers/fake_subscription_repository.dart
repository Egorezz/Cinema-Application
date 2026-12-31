import 'package:cinema_app/features/subscriptions/domain/failures/subscription_failure.dart';
import 'package:cinema_app/features/subscriptions/domain/repositories/subscription_repository.dart';

class FakeSubscriptionRepository implements SubscriptionRepository {
  FakeSubscriptionRepository({Set<int>? subscribed})
    : _subscribed = {...?subscribed};

  final Set<int> _subscribed;
  SubscriptionFailure? failure;
  Future<void>? writeHold;
  final List<String> calls = [];

  @override
  Future<bool> isSubscribed(int titleId) async {
    calls.add('isSubscribed($titleId)');
    _throwIfFailing();
    return _subscribed.contains(titleId);
  }

  @override
  Future<void> subscribe(int titleId) async {
    calls.add('subscribe($titleId)');
    await writeHold;
    _throwIfFailing();
    _subscribed.add(titleId);
  }

  @override
  Future<void> unsubscribe(int titleId) async {
    calls.add('unsubscribe($titleId)');
    await writeHold;
    _throwIfFailing();
    _subscribed.remove(titleId);
  }

  void _throwIfFailing() {
    final error = failure;
    if (error != null) throw error;
  }
}
