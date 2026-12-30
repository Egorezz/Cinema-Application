import 'package:cinema_app/features/subscriptions/domain/failures/subscription_failure.dart';
import 'package:cinema_app/features/subscriptions/domain/usecases/get_subscription_status.dart';
import 'package:cinema_app/features/subscriptions/domain/usecases/subscribe_to_series.dart';
import 'package:cinema_app/features/subscriptions/domain/usecases/unsubscribe_from_series.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef SubscriptionCubitFactory = SubscriptionCubit Function(int titleId);

class SubscriptionCubit extends Cubit<SubscriptionState> {
  SubscriptionCubit({
    required this._titleId,
    required this._getSubscriptionStatus,
    required this._subscribe,
    required this._unsubscribe,
  }) : super(const SubscriptionState());

  final int _titleId;
  final GetSubscriptionStatus _getSubscriptionStatus;
  final SubscribeToSeries _subscribe;
  final UnsubscribeFromSeries _unsubscribe;

  Future<void> load() async {
    if (state.status != SubscriptionStatus.loading) {
      emit(const SubscriptionState());
    }
    final bool isSubscribed;
    try {
      isSubscribed = await _getSubscriptionStatus(_titleId);
    } on SubscriptionFailure {
      if (isClosed) return;
      emit(const SubscriptionState(status: SubscriptionStatus.failure));
      return;
    }
    if (isClosed) return;
    emit(
      SubscriptionState(
        status: SubscriptionStatus.ready,
        isSubscribed: isSubscribed,
      ),
    );
  }

  Future<void> toggle() async {
    if (state.status != SubscriptionStatus.ready || state.isSaving) return;
    final wasSubscribed = state.isSubscribed;
    emit(
      SubscriptionState(
        status: SubscriptionStatus.ready,
        isSubscribed: !wasSubscribed,
        isSaving: true,
      ),
    );
    try {
      await (wasSubscribed ? _unsubscribe(_titleId) : _subscribe(_titleId));
    } on SubscriptionFailure catch (failure) {
      if (isClosed) return;
      emit(
        SubscriptionState(
          status: SubscriptionStatus.ready,
          isSubscribed: wasSubscribed,
          saveFailure: failure,
        ),
      );
      return;
    }
    if (isClosed) return;
    emit(
      SubscriptionState(
        status: SubscriptionStatus.ready,
        isSubscribed: !wasSubscribed,
      ),
    );
  }
}
