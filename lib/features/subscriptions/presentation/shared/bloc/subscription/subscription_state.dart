import 'package:cinema_app/features/subscriptions/domain/failures/subscription_failure.dart';
import 'package:equatable/equatable.dart';

enum SubscriptionStatus { loading, ready, failure }

class SubscriptionState extends Equatable {
  const SubscriptionState({
    this.status = SubscriptionStatus.loading,
    this.isSubscribed = false,
    this.isSaving = false,
    this.saveFailure,
  });

  final SubscriptionStatus status;
  final bool isSubscribed;
  final bool isSaving;
  final SubscriptionFailure? saveFailure;

  @override
  List<Object?> get props => [status, isSubscribed, isSaving, saveFailure];
}
