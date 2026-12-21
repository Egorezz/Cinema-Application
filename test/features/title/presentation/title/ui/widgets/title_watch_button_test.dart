import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_state.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_watch_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchButtonCubit extends MockCubit<WatchButtonState>
    implements WatchButtonCubit;

void main() {
  const buttonKey = Key('title_watch_button');

  late _MockWatchButtonCubit cubit;

  setUp(() => cubit = _MockWatchButtonCubit());

  Future<GoRouter> pump(WidgetTester tester, WatchButtonState state) async {
    when(() => cubit.state).thenReturn(state);
    final router = GoRouter(
      initialLocation: '/title/7',
      routes: [
        GoRoute(
          path: AppRoutes.title,
          builder: (context, _) => Scaffold(
            body: BlocProvider<WatchButtonCubit>.value(
              value: cubit,
              child: const TitleWatchButton(),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.watchEpisode,
          builder: (context, _) => const Text('episode player'),
        ),
        GoRoute(
          path: AppRoutes.watchMovie,
          builder: (context, _) => const Text('movie player'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    return router;
  }

  WatchButtonState success(WatchTarget target) =>
      WatchButtonState(status: WatchButtonStatus.success, target: target);

  bool isEnabled(WidgetTester tester) => tester
      .widget<ButtonStyleButton>(
        find.descendant(
          of: find.byKey(buttonKey),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      )
      .enabled;

  const episode = EpisodeWatchTarget(
    episodeId: 31,
    seasonNumber: 1,
    episodeNumber: 3,
    isAired: true,
    isContinuation: true,
  );

  testWidgets('TC7: an aired continued episode reads «Продолжить S1E3» and '
      'opens /watch/31 without t; a fresh one reads «Смотреть»', (
    tester,
  ) async {
    final router = await pump(tester, success(episode));

    expect(find.text('Продолжить S1E3'), findsOneWidget);
    await tester.tap(find.byKey(buttonKey));
    await tester.pumpAndSettle();
    final uri = router.routerDelegate.currentConfiguration.uri;
    expect(uri.path, '/watch/31');
    expect(uri.queryParameters.containsKey('t'), isFalse);

    await pump(
      tester,
      success(
        const EpisodeWatchTarget(
          episodeId: 31,
          seasonNumber: 1,
          episodeNumber: 1,
          isAired: true,
          isContinuation: false,
        ),
      ),
    );
    expect(find.text('Смотреть'), findsOneWidget);
  });

  testWidgets('TC8: a continued movie reads «Продолжить» and opens '
      '/watch/movie/7; a fresh one reads «Смотреть»', (tester) async {
    final router = await pump(
      tester,
      success(const MovieWatchTarget(titleId: 7, isContinuation: true)),
    );

    expect(find.text('Продолжить'), findsOneWidget);
    await tester.tap(find.byKey(buttonKey));
    await tester.pumpAndSettle();
    final uri = router.routerDelegate.currentConfiguration.uri;
    expect(uri.path, '/watch/movie/7');
    expect(uri.queryParameters.containsKey('t'), isFalse);

    await pump(
      tester,
      success(const MovieWatchTarget(titleId: 7, isContinuation: false)),
    );
    expect(find.text('Смотреть'), findsOneWidget);
  });

  testWidgets('TC9: an unaired episode shows a disabled release date or '
      '«Скоро»', (tester) async {
    final cases = {
      'Серия выйдет 05.03': EpisodeWatchTarget(
        episodeId: 31,
        seasonNumber: 1,
        episodeNumber: 1,
        isAired: false,
        isContinuation: false,
        airDate: DateTime.utc(2026, 3, 5),
      ),
      'Серия выйдет 05.03.2027': EpisodeWatchTarget(
        episodeId: 31,
        seasonNumber: 1,
        episodeNumber: 1,
        isAired: false,
        isContinuation: false,
        airDate: DateTime.utc(2027, 3, 5),
        airsInCurrentYear: false,
      ),
      'Скоро': const EpisodeWatchTarget(
        episodeId: 31,
        seasonNumber: 1,
        episodeNumber: 1,
        isAired: false,
        isContinuation: false,
      ),
    };
    for (final MapEntry(key: label, value: target) in cases.entries) {
      await pump(tester, success(target));

      expect(find.text(label), findsOneWidget, reason: label);
      expect(isEnabled(tester), isFalse, reason: label);
      expect(find.byIcon(Icons.play_arrow), findsNothing, reason: label);
    }
  });

  testWidgets('TC10: no target and failure hide the button; loading shows a '
      'skeleton instead of it', (tester) async {
    await pump(
      tester,
      const WatchButtonState(status: WatchButtonStatus.success),
    );
    expect(find.byKey(buttonKey), findsNothing);

    await pump(
      tester,
      const WatchButtonState(status: WatchButtonStatus.failure),
    );
    expect(find.byKey(buttonKey), findsNothing);

    await pump(tester, const WatchButtonState());
    expect(find.byKey(buttonKey), findsNothing);
    expect(find.byKey(TitleWatchButton.skeletonKey), findsOneWidget);
  });
}
