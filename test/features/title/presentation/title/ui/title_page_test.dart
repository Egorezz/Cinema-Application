import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_state.dart';
import 'package:cinema_app/features/title/presentation/title/ui/title_page.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_poster.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockTitleCubit extends MockCubit<TitleState> implements TitleCubit;

void main() {
  const full = TitleDetails(
    id: 7,
    type: TitleType.series,
    title: 'Тьма',
    originalTitle: 'Dark',
    overview: 'Пропажа детей в маленьком городе.',
    posterPath: '/poster.jpg',
    backdropPath: '/backdrop.jpg',
    year: 2017,
    rating: 8,
    genres: ['Драма', 'Триллер'],
  );

  late _MockTitleCubit cubit;

  setUp(() {
    cubit = _MockTitleCubit();
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  Future<GoRouter> pumpPage(
    WidgetTester tester,
    TitleState state, {
    Size size = const Size(800, 1200),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => cubit.state).thenReturn(state);
    final router = GoRouter(
      initialLocation: '/title/7',
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, _) => const Text('home'),
        ),
        GoRoute(
          path: AppRoutes.title,
          builder: (context, _) => BlocProvider<TitleCubit>.value(
            value: cubit,
            child: const TitlePage(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    return router;
  }

  const success = TitleState(status: TitleStatus.success, details: full);

  testWidgets('TC14: mobile shows every field with the poster above the '
      'texts', (tester) async {
    await pumpPage(tester, success, size: const Size(360, 800));

    for (final text in [
      'Тьма',
      'Dark',
      '2017',
      '8,0',
      'Драма',
      'Триллер',
      'Пропажа детей в маленьком городе.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    final hero = tester.getRect(find.byKey(const Key('title_hero')));
    final poster = tester.getRect(find.byKey(const Key('title_poster')));
    final name = tester.getRect(find.byKey(const Key('title_name')));
    final overview = tester.getRect(find.byKey(const Key('title_overview')));
    expect(poster.bottom, lessThanOrEqualTo(name.top));
    expect(poster.left, lessThan(name.right));
    expect(name.left, lessThan(poster.right));
    expect(hero.contains(poster.topLeft), isTrue);
    expect(hero.contains(name.bottomRight), isTrue);
    expect(overview.top, greaterThanOrEqualTo(hero.bottom));
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(768, 1024), Size(1920, 1080)]) {
    testWidgets('TC15: at ${size.width.toInt()} px the poster is left of the '
        'texts inside a full-width hero', (tester) async {
      await pumpPage(tester, success, size: size);

      final hero = tester.getRect(find.byKey(const Key('title_hero')));
      final poster = tester.getRect(find.byKey(const Key('title_poster')));
      final name = tester.getRect(find.byKey(const Key('title_name')));
      final overview = tester.getRect(find.byKey(const Key('title_overview')));
      expect(poster.right, lessThanOrEqualTo(name.left));
      expect(hero.contains(poster.topLeft), isTrue);
      expect(hero.contains(name.bottomRight), isTrue);
      expect(hero.width, size.width);
      expect(overview.top, greaterThanOrEqualTo(hero.bottom));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('TC16: missing optional values are hidden and the poster '
      'falls back to the placeholder', (tester) async {
    await pumpPage(
      tester,
      const TitleState(
        status: TitleStatus.success,
        details: TitleDetails(id: 7, type: TitleType.movie, title: 'Тьма'),
      ),
    );

    for (final key in [
      'title_year',
      'title_rating',
      'title_overview',
      'title_genres',
      'title_backdrop',
    ]) {
      expect(find.byKey(Key(key)), findsNothing, reason: key);
    }
    expect(find.text('Dark'), findsNothing);
    expect(find.byKey(const Key('title_hero')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('title_poster')),
        matching: find.byType(PosterPlaceholder),
      ),
      findsOneWidget,
    );
  });

  testWidgets('TC26: a long title and many genres do not overflow on mobile', (
    tester,
  ) async {
    final genres = [for (var i = 1; i <= 8; i++) 'Жанр номер $i'];
    await pumpPage(
      tester,
      TitleState(
        status: TitleStatus.success,
        details: TitleDetails(
          id: 7,
          type: TitleType.series,
          title: List.filled(120, 'Я').join(),
          genres: genres,
        ),
      ),
      size: const Size(360, 800),
    );

    for (final genre in genres) {
      expect(find.text(genre), findsOneWidget, reason: genre);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('TC17: loading shows the header skeleton', (tester) async {
    await pumpPage(tester, const TitleState());

    expect(find.byKey(const Key('title_header_skeleton')), findsOneWidget);
  });

  testWidgets('TC27: the skeleton poster has the real poster width on '
      'mobile', (tester) async {
    await pumpPage(tester, const TitleState(), size: const Size(360, 800));

    expect(
      tester.getSize(find.byKey(const Key('title_poster_skeleton'))).width,
      TitlePoster.widthOf(ScreenSize.mobile),
    );
  });

  testWidgets('TC28: a backdrop that fails to load keeps the dark hero '
      'instead of the poster placeholder', (tester) async {
    await pumpPage(tester, success);
    await tester.pumpAndSettle();

    final backdrop = find.byKey(const Key('title_backdrop'));
    expect(
      find.descendant(of: backdrop, matching: find.byType(PosterPlaceholder)),
      findsNothing,
    );
    expect(
      find.descendant(
        of: backdrop,
        matching: find.byKey(const Key('title_backdrop_fallback')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('TC18: an unknown failure shows the error view and retries', (
    tester,
  ) async {
    await pumpPage(
      tester,
      const TitleState(
        status: TitleStatus.failure,
        failure: TitleUnknownFailure(),
      ),
    );

    expect(find.byType(ErrorView), findsOneWidget);
    await tester.tap(find.text(AppStrings.retry));
    verify(() => cubit.retry()).called(1);
  });

  testWidgets('TC19: a network failure shows the offline view', (tester) async {
    await pumpPage(
      tester,
      const TitleState(
        status: TitleStatus.failure,
        failure: TitleNetworkFailure(),
      ),
    );

    expect(find.byType(OfflineView), findsOneWidget);
  });

  testWidgets('TC20: not found offers a way home', (tester) async {
    final router = await pumpPage(
      tester,
      const TitleState(status: TitleStatus.notFound),
    );

    expect(find.byKey(const Key('title_not_found')), findsOneWidget);
    await tester.tap(find.text(AppStrings.toHome));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), AppRoutes.home);
    expect(find.text('home'), findsOneWidget);
  });
}
