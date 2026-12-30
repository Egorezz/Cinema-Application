import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/features/subscriptions/domain/failures/subscription_failure.dart';
import 'package:cinema_app/features/subscriptions/domain/usecases/get_subscription_status.dart';
import 'package:cinema_app/features/subscriptions/domain/usecases/subscribe_to_series.dart';
import 'package:cinema_app/features/subscriptions/domain/usecases/unsubscribe_from_series.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_cubit.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../../helpers/fake_subscription_repository.dart';

void main() {
  const failure = SubscriptionNetworkFailure();

  late FakeSubscriptionRepository repository;

  setUp(() => repository = FakeSubscriptionRepository());

  SubscriptionCubit build() => SubscriptionCubit(
    titleId: 7,
    getSubscriptionStatus: GetSubscriptionStatus(repository: repository),
    subscribe: SubscribeToSeries(repository: repository),
    unsubscribe: UnsubscribeFromSeries(repository: repository),
  );

  SubscriptionState ready({
    required bool isSubscribed,
    bool isSaving = false,
    SubscriptionFailure? saveFailure,
  }) => SubscriptionState(
    status: SubscriptionStatus.ready,
    isSubscribed: isSubscribed,
    isSaving: isSaving,
    saveFailure: saveFailure,
  );

  for (final isSubscribed in [true, false]) {
    blocTest<SubscriptionCubit, SubscriptionState>(
      '7.8-TC6: load emits the stored state ($isSubscribed)',
      setUp: () => repository = FakeSubscriptionRepository(
        subscribed: {if (isSubscribed) 7},
      ),
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => [ready(isSubscribed: isSubscribed)],
    );
  }

  blocTest<SubscriptionCubit, SubscriptionState>(
    '7.8-TC7: a failed load can be retried',
    setUp: () => repository.failure = failure,
    build: build,
    act: (cubit) async {
      await cubit.load();
      repository.failure = null;
      await cubit.load();
    },
    expect: () => [
      const SubscriptionState(status: SubscriptionStatus.failure),
      const SubscriptionState(),
      ready(isSubscribed: false),
    ],
  );

  for (final (wasSubscribed, call) in [
    (false, 'subscribe(7)'),
    (true, 'unsubscribe(7)'),
  ]) {
    test('7.8-TC8: toggle switches at once and then sends $call', () async {
      final write = Completer<void>();
      repository = FakeSubscriptionRepository(
        subscribed: {if (wasSubscribed) 7},
      )..writeHold = write.future;
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();
      repository.calls.clear();

      final toggled = cubit.toggle();

      expect(cubit.state, ready(isSubscribed: !wasSubscribed, isSaving: true));

      write.complete();
      await toggled;

      expect(cubit.state, ready(isSubscribed: !wasSubscribed));
      expect(repository.calls, [call]);
    });
  }

  blocTest<SubscriptionCubit, SubscriptionState>(
    '7.8-TC9: a failed write rolls back and the next success clears the '
    'failure',
    build: build,
    seed: () => ready(isSubscribed: false),
    act: (cubit) async {
      repository.failure = failure;
      await cubit.toggle();
      repository.failure = null;
      await cubit.toggle();
    },
    expect: () => [
      ready(isSubscribed: true, isSaving: true),
      ready(isSubscribed: false, saveFailure: failure),
      ready(isSubscribed: true, isSaving: true),
      ready(isSubscribed: true),
    ],
  );

  blocTest<SubscriptionCubit, SubscriptionState>(
    '7.8-TC10: toggle is ignored while loading and during a write',
    build: build,
    act: (cubit) async {
      await cubit.toggle();
      await cubit.load();
      final write = Completer<void>();
      repository.writeHold = write.future;
      final first = cubit.toggle();
      await cubit.toggle();
      write.complete();
      await first;
    },
    expect: () => [
      ready(isSubscribed: false),
      ready(isSubscribed: true, isSaving: true),
      ready(isSubscribed: true),
    ],
    verify: (_) =>
        expect(repository.calls, ['isSubscribed(7)', 'subscribe(7)']),
  );

  for (final error in [null, failure]) {
    test('7.8-TC11: closing during a write ignores its result '
        '(${error == null ? 'success' : 'failure'})', () async {
      final write = Completer<void>();
      final cubit = build();
      await cubit.load();
      repository
        ..writeHold = write.future
        ..failure = error;

      final toggled = cubit.toggle();
      await cubit.close();
      write.complete();

      await expectLater(toggled, completes);
      expect(cubit.state, ready(isSubscribed: true, isSaving: true));
    });
  }
}
