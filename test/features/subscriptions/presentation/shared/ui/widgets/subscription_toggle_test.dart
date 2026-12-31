import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/l10n/subscription_strings.dart';
import 'package:cinema_app/features/subscriptions/domain/failures/subscription_failure.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_cubit.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_state.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/ui/widgets/subscription_toggle.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockSubscriptionCubit extends MockCubit<SubscriptionState>
    implements SubscriptionCubit;

void main() {
  const notSubscribed = SubscriptionState(status: SubscriptionStatus.ready);
  const subscribed = SubscriptionState(
    status: SubscriptionStatus.ready,
    isSubscribed: true,
  );
  final button = find.byKey(const Key('subscribe_button'));
  final skeleton = find.byKey(const Key('subscription_skeleton'));
  final retry = find.byKey(const Key('subscription_retry'));

  late _MockSubscriptionCubit cubit;

  setUp(() {
    cubit = _MockSubscriptionCubit();
    when(() => cubit.toggle()).thenAnswer((_) async {});
  });

  Future<void> pumpToggle(
    WidgetTester tester,
    SubscriptionState state, {
    bool isEnded = false,
    Stream<SubscriptionState> changes = const Stream.empty(),
  }) async {
    whenListen(cubit, changes, initialState: state);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<SubscriptionCubit>.value(
            value: cubit,
            child: SubscriptionToggle(isEnded: isEnded),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('7.8-TC12: loading shows the skeleton without a button', (
    tester,
  ) async {
    await pumpToggle(tester, const SubscriptionState());

    expect(skeleton, findsOneWidget);
    expect(button, findsNothing);
  });

  for (final (state, label) in const [
    (notSubscribed, SubscriptionStrings.subscribe),
    (subscribed, SubscriptionStrings.subscribed),
  ]) {
    testWidgets('7.8-TC12: ready shows «$label» and a tap toggles', (
      tester,
    ) async {
      await pumpToggle(tester, state);

      await tester.tap(find.text(label));

      verify(() => cubit.toggle()).called(1);
    });
  }

  testWidgets('7.8-TC12: saving keeps the new label and disables the button', (
    tester,
  ) async {
    await pumpToggle(
      tester,
      const SubscriptionState(
        status: SubscriptionStatus.ready,
        isSubscribed: true,
        isSaving: true,
      ),
    );

    expect(find.text(SubscriptionStrings.subscribed), findsOneWidget);
    expect(tester.widget<OutlinedButton>(button).enabled, isFalse);
  });

  for (final (failure, message) in const [
    (SubscriptionUnavailableFailure(), SubscriptionStrings.unavailable),
    (SubscriptionNetworkFailure(), AppStrings.offlineMessage),
    (SubscriptionUnknownFailure(), SubscriptionStrings.saveFailed),
  ]) {
    testWidgets('7.8-TC13: a failed write shows «$message»', (tester) async {
      await pumpToggle(
        tester,
        notSubscribed,
        changes: Stream.value(
          SubscriptionState(
            status: SubscriptionStatus.ready,
            saveFailure: failure,
          ),
        ),
      );
      await tester.pump();

      expect(find.text(message), findsOneWidget);
    });
  }

  for (final (name, state) in const [
    ('loading', SubscriptionState()),
    ('not subscribed', notSubscribed),
  ]) {
    testWidgets('7.8-TC15: an ended series shows only the label ($name)', (
      tester,
    ) async {
      await pumpToggle(tester, state, isEnded: true);

      expect(find.text(SubscriptionStrings.seriesEnded), findsOneWidget);
      expect(button, findsNothing);
      expect(skeleton, findsNothing);
      expect(retry, findsNothing);
    });
  }

  testWidgets('7.8-TC16: a subscriber of an ended series can unsubscribe', (
    tester,
  ) async {
    await pumpToggle(tester, subscribed, isEnded: true);

    expect(find.text(SubscriptionStrings.seriesEnded), findsOneWidget);
    await tester.tap(find.text(SubscriptionStrings.unsubscribe));

    verify(() => cubit.toggle()).called(1);
  });

  for (final (testCase, name, result, isButtonShown) in const [
    ('TC22', 'successful', notSubscribed, false),
    (
      'TC23',
      'failed',
      SubscriptionState(
        status: SubscriptionStatus.ready,
        isSubscribed: true,
        saveFailure: SubscriptionUnknownFailure(),
      ),
      true,
    ),
  ]) {
    testWidgets('7.8-$testCase: on an ended series a pending unsubscribe keeps '
        'the disabled button until a $name result', (tester) async {
      final changes = StreamController<SubscriptionState>();
      addTearDown(changes.close);
      await pumpToggle(
        tester,
        subscribed,
        isEnded: true,
        changes: changes.stream,
      );

      changes.add(
        const SubscriptionState(
          status: SubscriptionStatus.ready,
          isSaving: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(SubscriptionStrings.unsubscribe), findsOneWidget);
      expect(tester.widget<OutlinedButton>(button).enabled, isFalse);

      changes.add(result);
      await tester.pumpAndSettle();

      expect(find.text(SubscriptionStrings.seriesEnded), findsOneWidget);
      if (isButtonShown) {
        expect(find.text(SubscriptionStrings.unsubscribe), findsOneWidget);
        expect(tester.widget<OutlinedButton>(button).enabled, isTrue);
        expect(find.text(SubscriptionStrings.saveFailed), findsOneWidget);
      } else {
        expect(button, findsNothing);
      }
    });
  }
}
