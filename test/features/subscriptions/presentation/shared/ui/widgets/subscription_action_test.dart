import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/l10n/subscription_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_cubit.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_state.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/ui/widgets/subscription_action.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockSubscriptionCubit extends MockCubit<SubscriptionState>
    implements SubscriptionCubit;

void main() {
  late _MockSubscriptionCubit cubit;
  late List<int> requests;

  setUp(() {
    cubit = _MockSubscriptionCubit();
    when(() => cubit.load()).thenAnswer((_) async {});
    requests = [];
  });

  Future<GoRouter> pumpAction(
    WidgetTester tester, {
    String? viewerId,
    bool isEnded = false,
  }) async {
    final router = GoRouter(
      initialLocation: '/title/7?season=2',
      routes: [
        GoRoute(
          path: AppRoutes.title,
          builder: (context, state) => Scaffold(
            body: SubscriptionAction(
              titleId: 7,
              isEnded: isEnded,
              viewerId: viewerId,
              cubitFactory: (titleId) {
                requests.add(titleId);
                return cubit;
              },
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const Text('login'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    return router;
  }

  testWidgets('7.8-TC12: a signed-in viewer loads the state once and a failed '
      'load is retried', (tester) async {
    when(
      () => cubit.state,
    ).thenReturn(const SubscriptionState(status: SubscriptionStatus.failure));
    await pumpAction(tester, viewerId: 'u1');

    expect(requests, [7]);
    verify(() => cubit.load()).called(1);

    await tester.tap(find.byKey(const Key('subscription_retry')));

    verify(() => cubit.load()).called(1);
  });

  testWidgets('7.8-TC14: a guest is sent to login with the way back and no '
      'request', (tester) async {
    final router = await pumpAction(tester);

    await tester.tap(find.text(SubscriptionStrings.subscribe));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, AppRoutes.login);
    expect(
      router.state.uri.queryParameters[AppRoutes.returnToParam],
      '/title/7?season=2',
    );
    expect(requests, isEmpty);
  });

  testWidgets('7.8-TC15: a guest sees only the ended label on an ended '
      'series', (tester) async {
    await pumpAction(tester, isEnded: true);

    expect(find.text(SubscriptionStrings.seriesEnded), findsOneWidget);
    expect(find.byKey(const Key('subscribe_button')), findsNothing);
    expect(requests, isEmpty);
  });

  testWidgets('7.8-TC15: a failed load on an ended series shows the label and '
      'a retry', (tester) async {
    when(
      () => cubit.state,
    ).thenReturn(const SubscriptionState(status: SubscriptionStatus.failure));
    await pumpAction(tester, viewerId: 'u1', isEnded: true);

    expect(find.text(SubscriptionStrings.seriesEnded), findsOneWidget);
    expect(find.byKey(const Key('subscribe_button')), findsNothing);
    verify(() => cubit.load()).called(1);

    await tester.tap(find.byKey(const Key('subscription_retry')));

    verify(() => cubit.load()).called(1);
  });
}
