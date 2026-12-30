import 'dart:async';

import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/core/l10n/catalog_strings.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/l10n/subscription_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/not_found_page.dart';
import 'package:cinema_app/core/ui/widgets/home_logo_link.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/user_role.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/player/domain/entities/playback_snapshot.dart';
import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_app_locator.dart';
import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_home_repository.dart';
import '../helpers/fake_player.dart';
import '../helpers/fake_subscription_repository.dart';
import '../helpers/fake_title_details_repository.dart';
import '../helpers/fake_titles_repository.dart';

void main() {
  const user = AuthUser(id: 'u1', email: 'user@cinema.local');
  const other = AuthUser(id: 'u2', email: 'other@cinema.local');

  Future<void> pumpAt(
    WidgetTester tester,
    String location, {
    FakeAuthRepository? repository,
    FakeUserRoleRepository? roles,
    bool isAdmin = false,
    Uri? launchUri,
    String? recoveringUserId,
    String? foreignRecoveringUserId,
    FakeHomeRepository? home,
    FakeTitlesRepository? titles,
    FakeTitleDetailsRepository? titleDetails,
    FakeVideoSourceRepository? videoSources,
    FakePlaybackEngine? engine,
    FakeSubscriptionRepository? subscriptions,
    bool settle = true,
    Size size = const Size(800, 1000),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CinemaApp(
        key: UniqueKey(),
        locator: await FakeAppLocator(
          authRepository: repository,
          roleRepository: roles,
          isAdmin: isAdmin,
          launchUri: launchUri,
          recoveringUserId: recoveringUserId,
          foreignRecoveringUserId: foreignRecoveringUserId,
          homeRepository: home,
          titlesRepository: titles,
          titleDetailsRepository: titleDetails,
          videoSourceRepository: videoSources,
          playbackEngine: engine,
          subscriptionRepository: subscriptions,
        ).create(),
        initialLocation: location,
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
      return;
    }
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump();
    }
  }

  GoRouter routerOf(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first));

  String currentLocation(WidgetTester tester) =>
      routerOf(tester).state.uri.toString();

  Future<void> logIn(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('login_email')),
      'user@cinema.local',
    );
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'user12345',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
  }

  testWidgets('TC2: deep link /about shows AboutPage', (tester) async {
    await pumpAt(tester, AppRoutes.about);

    expect(find.byKey(const Key('about_page')), findsOneWidget);
    expect(find.byKey(const Key('home_page')), findsNothing);
  });

  for (final (path, pageKey) in const [
    (AppRoutes.login, 'login_page'),
    (AppRoutes.register, 'register_page'),
  ]) {
    testWidgets('TC17: deep link $path opens its page', (tester) async {
      await pumpAt(tester, path);

      expect(find.byKey(Key(pageKey)), findsOneWidget);
    });
  }

  testWidgets('TC3: unknown path shows NotFoundPage with a way home', (
    tester,
  ) async {
    await pumpAt(tester, '/no-such-page');

    expect(find.byType(NotFoundPage), findsOneWidget);
    expect(find.text('/no-such-page'), findsOneWidget);

    await tester.tap(find.text(AppStrings.toHome));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home_page')), findsOneWidget);
  });

  testWidgets('TC4: tapping the about link on home opens AboutPage', (
    tester,
  ) async {
    await pumpAt(tester, AppRoutes.home);

    await tester.tap(find.text(AppStrings.aboutLink));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('about_page')), findsOneWidget);
  });

  testWidgets('TC83: TC8 guest on /watch/1 logs in and returns to /watch/1', (
    tester,
  ) async {
    await pumpAt(tester, '/watch/1');
    expect(find.byKey(const Key('login_page')), findsOneWidget);

    await logIn(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('player_page')), findsOneWidget);
    expect(currentLocation(tester), '/watch/1');
  });

  testWidgets('TC83: TC9 signing out on /profile redirects to login', (
    tester,
  ) async {
    final repository = FakeAuthRepository(user: user);
    await pumpAt(tester, AppRoutes.profile, repository: repository);
    expect(find.byKey(const Key('coming_soon_profile')), findsOneWidget);

    repository.emit(null);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_page')), findsOneWidget);
  });

  final recoveryLaunch = Uri.parse(
    'http://localhost:3000/reset-password?code=x',
  );

  testWidgets('TC83: TC16 TC52 regression — a recovery request opens the '
      'reset-password form', (tester) async {
    final repository = FakeAuthRepository(user: user);
    await pumpAt(
      tester,
      AppRoutes.home,
      repository: repository,
      launchUri: recoveryLaunch,
    );

    repository.emitRecovery();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reset_password_page')), findsOneWidget);
    expect(find.byKey(const Key('reset_password_new')), findsOneWidget);
  });

  testWidgets('TC83: TC17 a recovery request on /reset-password does not '
      'navigate again', (tester) async {
    final repository = FakeAuthRepository(user: user);
    await pumpAt(
      tester,
      AppRoutes.resetPassword,
      repository: repository,
      launchUri: recoveryLaunch,
    );

    repository.emitRecovery();
    await tester.pumpAndSettle();

    expect(currentLocation(tester), AppRoutes.resetPassword);
    expect(find.byKey(const Key('reset_password_page')), findsOneWidget);
    expect(find.byKey(const Key('reset_password_new')), findsOneWidget);
  });

  for (final (path, pageKey) in const [
    (AppRoutes.subscriptions, 'coming_soon_subscriptions'),
    (AppRoutes.profile, 'coming_soon_profile'),
    (AppRoutes.admin, 'coming_soon_admin'),
  ]) {
    testWidgets('TC82: TC14 signed-in admin deep link $path opens $pageKey', (
      tester,
    ) async {
      await pumpAt(
        tester,
        path,
        repository: FakeAuthRepository(user: user),
        isAdmin: true,
      );

      expect(find.byKey(Key(pageKey)), findsOneWidget);
    });
  }

  for (final path in const ['/watch/1', '/watch/movie/5']) {
    testWidgets('TC16: signed-in user deep link $path opens the player', (
      tester,
    ) async {
      await pumpAt(tester, path, repository: FakeAuthRepository(user: user));

      expect(find.byKey(const Key('player_page')), findsOneWidget);
    });
  }

  testWidgets('5.6-TC5: signed-in deep link /watch/7?t=120 seeks to 2:00 once '
      'the duration is known', (tester) async {
    final engine = FakePlaybackEngine();
    await pumpAt(
      tester,
      '/watch/7?t=120',
      repository: FakeAuthRepository(user: user),
      videoSources: FakeVideoSourceRepository(
        result: [
          VideoSource(
            id: 1,
            url: Uri.parse('https://cdn.example.com/7.m3u8'),
            format: VideoFormat.hls,
          ),
        ],
      ),
      engine: engine,
      settle: false,
    );
    expect(find.byKey(const Key('player_page')), findsOneWidget);

    engine.snapshotController.add(
      const PlaybackSnapshot(duration: Duration(seconds: 600)),
    );
    await tester.pump();

    expect(engine.seeks, [const Duration(seconds: 120)]);
  });

  testWidgets('5.6-TC6: a guest on /watch/1?t=120 logs in and returns with '
      'the start kept', (tester) async {
    await pumpAt(tester, '/watch/1?t=120');
    expect(find.byKey(const Key('login_page')), findsOneWidget);

    await logIn(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('player_page')), findsOneWidget);
    expect(currentLocation(tester), '/watch/1?t=120');
  });

  testWidgets('TC22: signed-in /watch/abc shows NotFoundPage', (tester) async {
    await pumpAt(
      tester,
      '/watch/abc',
      repository: FakeAuthRepository(user: user),
    );

    expect(find.byType(NotFoundPage), findsOneWidget);
    expect(find.byKey(const Key('player_page')), findsNothing);
  });

  testWidgets('TC81: /admin sends a guest to login and a non-admin home', (
    tester,
  ) async {
    await pumpAt(tester, AppRoutes.admin);

    expect(find.byKey(const Key('login_page')), findsOneWidget);
    expect(routerOf(tester).state.uri.queryParameters['from'], '/admin');

    await pumpAt(
      tester,
      AppRoutes.admin,
      repository: FakeAuthRepository(user: user),
    );

    expect(find.byKey(const Key('home_page')), findsOneWidget);
    expect(currentLocation(tester), AppRoutes.home);
  });

  testWidgets('TC90: after login the router waits for the access and goes '
      'straight to the return path', (tester) async {
    final roles = FakeUserRoleRepository();
    final pending = Completer<UserRole>();
    roles.pending = pending;
    await pumpAt(tester, '/watch/1', roles: roles);

    await logIn(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_page')), findsOneWidget);
    expect(currentLocation(tester), '/login?from=%2Fwatch%2F1');

    pending.complete(UserRole.user);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('player_page')), findsOneWidget);
    expect(currentLocation(tester), '/watch/1');
  });

  Future<FakeAuthRepository> pumpRecovering(WidgetTester tester) async {
    final repository = FakeAuthRepository(user: user);
    await pumpAt(
      tester,
      AppRoutes.home,
      repository: repository,
      launchUri: recoveryLaunch,
    );
    repository.emitRecovery();
    await tester.pumpAndSettle();
    expect(currentLocation(tester), AppRoutes.resetPassword);
    return repository;
  }

  testWidgets('TC95: recovery keeps every page on /reset-password until '
      'finished', (tester) async {
    await pumpRecovering(tester);

    for (final location in const [AppRoutes.profile, AppRoutes.home]) {
      routerOf(tester).go(location);
      await tester.pumpAndSettle();

      expect(currentLocation(tester), AppRoutes.resetPassword);
      expect(find.byKey(const Key('reset_password_new')), findsOneWidget);
    }

    tester
        .element(find.byKey(const Key('reset_password_page')))
        .read<AuthCubit>()
        .finishPasswordRecovery();
    await tester.pumpAndSettle();
    routerOf(tester).go(AppRoutes.profile);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('coming_soon_profile')), findsOneWidget);
  });

  testWidgets('TC115: regression — a reload during recovery lands on the '
      'reset-password form', (tester) async {
    await pumpAt(
      tester,
      AppRoutes.profile,
      repository: FakeAuthRepository(user: user),
      recoveringUserId: user.id,
    );

    expect(currentLocation(tester), AppRoutes.resetPassword);
    expect(find.byKey(const Key('reset_password_new')), findsOneWidget);
    expect(find.byKey(const Key('reset_password_invalid')), findsNothing);
  });

  testWidgets('TC104: sign-out during recovery ends the phase', (tester) async {
    final repository = await pumpRecovering(tester);

    repository.emit(null);
    await tester.pumpAndSettle();
    routerOf(tester).go(AppRoutes.profile);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_page')), findsOneWidget);
    expect(routerOf(tester).state.uri.queryParameters['from'], '/profile');
  });

  testWidgets('TC98: an account switch never shows /admin with the previous '
      "user's access", (tester) async {
    final repository = FakeAuthRepository(user: user);
    final roles = FakeUserRoleRepository(role: UserRole.admin);
    await pumpAt(tester, AppRoutes.admin, repository: repository, roles: roles);
    expect(find.byKey(const Key('coming_soon_admin')), findsOneWidget);

    final pending = Completer<UserRole>();
    roles.pending = pending;
    repository.emit(other);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('coming_soon_admin')), findsNothing);
    expect(routerOf(tester).state.uri.path, AppRoutes.login);
    expect(routerOf(tester).state.uri.queryParameters['from'], '/admin');

    pending.complete(UserRole.user);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home_page')), findsOneWidget);
    expect(currentLocation(tester), AppRoutes.home);
  });

  testWidgets('TC141: a recovery in another tab leaves this tab a guest that '
      'is sent to login, never to /reset-password', (tester) async {
    await pumpAt(
      tester,
      AppRoutes.profile,
      repository: FakeAuthRepository(user: user),
      foreignRecoveringUserId: user.id,
    );

    expect(find.byKey(const Key('login_page')), findsOneWidget);
    expect(routerOf(tester).state.uri.path, AppRoutes.login);
    expect(routerOf(tester).state.uri.queryParameters['from'], '/profile');
  });

  testWidgets('5.2-TC21: a guest opens /title/42 and sees the title with the '
      'home logo link', (tester) async {
    final details = FakeTitleDetailsRepository(
      result: const TitleDetails(
        id: 42,
        type: TitleType.movie,
        title: 'Синтел',
      ),
    );
    await pumpAt(tester, '/title/42', titleDetails: details);

    expect(find.byKey(const Key('title_page')), findsOneWidget);
    expect(find.byKey(const Key('title_name')), findsOneWidget);
    expect(find.text('Синтел'), findsOneWidget);
    expect(find.byType(HomeLogoLink), findsOneWidget);
    expect(details.calls, [42]);
    expect(currentLocation(tester), '/title/42');
  });

  testWidgets('5.3-TC12: changing ?season on the real title route keeps the '
      'cubit and selects the new season', (tester) async {
    final details = FakeTitleDetailsRepository(
      result: const TitleDetails(
        id: 7,
        type: TitleType.series,
        title: 'Тьма',
        seasonNumbers: [1, 2],
      ),
    );
    await pumpAt(tester, '/title/7', titleDetails: details);

    routerOf(tester).go('/title/7?season=2');
    await tester.pumpAndSettle();

    final bar = tester.widget<TabBar>(find.byType(TabBar));
    final index = bar.controller?.index;
    expect(index == null ? null : (bar.tabs[index] as Tab).text, 'Сезон 2');
    expect(details.calls, [7]);
    expect(currentLocation(tester), '/title/7?season=2');
  });

  for (final path in const [
    '/title/abc',
    '/title/0',
    '/title/042',
    '/title/+42',
  ]) {
    testWidgets('5.2-TC22: $path shows NotFoundPage', (tester) async {
      await pumpAt(tester, path);

      expect(find.byType(NotFoundPage), findsOneWidget);
      expect(find.byKey(const Key('title_page')), findsNothing);
    });
  }

  testWidgets('TC15: signing in and out on home refreshes continue watching', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final home = FakeHomeRepository(
      popularResult: const [
        HomeTitle(id: 9, type: TitleType.movie, title: 'Хит'),
      ],
    );
    await pumpAt(tester, AppRoutes.home, repository: repository, home: home);

    expect(home.continueWatchingCalls, 1);
    expect(find.text(CatalogStrings.continueWatching), findsNothing);

    home.continueWatchingResult = const [
      ContinueWatchingItem(
        titleId: 3,
        type: TitleType.movie,
        title: 'Начатый фильм',
      ),
    ];
    repository.emit(user);
    await tester.pumpAndSettle();

    expect(home.continueWatchingCalls, 2);
    expect(find.text(CatalogStrings.continueWatching), findsOneWidget);

    home.continueWatchingResult = const [];
    repository.emit(null);
    await tester.pumpAndSettle();

    expect(home.continueWatchingCalls, 3);
    expect(find.text(CatalogStrings.continueWatching), findsNothing);
  });

  testWidgets('TC21: switching to another signed-in user refreshes continue '
      'watching', (tester) async {
    final repository = FakeAuthRepository();
    final home = FakeHomeRepository();
    await pumpAt(tester, AppRoutes.home, repository: repository, home: home);
    repository.emit(user);
    await tester.pumpAndSettle();
    final callsAfterSignIn = home.continueWatchingCalls;

    repository.emit(other);
    await tester.pumpAndSettle();

    expect(home.continueWatchingCalls, greaterThan(callsAfterSignIn));
  });

  FakeTitlesRepository catalog() => FakeTitlesRepository(
    titles: const [
      HomeTitle(id: 1, type: TitleType.movie, title: 'Фильм 1'),
      HomeTitle(id: 2, type: TitleType.movie, title: 'Фильм 2'),
      HomeTitle(id: 3, type: TitleType.series, title: 'Сериал 3'),
    ],
  );

  Finder card(int id) => find.byKey(Key('titles_item_$id'));

  testWidgets('TC23: guest deep link /titles?type=series shows only series', (
    tester,
  ) async {
    await pumpAt(tester, '/titles?type=series', titles: catalog());

    expect(find.byKey(const Key('titles_page')), findsOneWidget);
    expect(currentLocation(tester), '/titles?type=series');
    expect(card(3), findsOneWidget);
    expect(card(1), findsNothing);
    expect(card(2), findsNothing);
  });

  testWidgets('TC24: unknown type shows all titles', (tester) async {
    await pumpAt(tester, '/titles?type=bogus', titles: catalog());

    expect(card(1), findsOneWidget);
    expect(card(2), findsOneWidget);
    expect(card(3), findsOneWidget);
  });

  testWidgets('TC25: switching type on /titles reloads the grid', (
    tester,
  ) async {
    await pumpAt(tester, '/titles?type=series', titles: catalog());

    routerOf(tester).go(AppRoutes.titlesLocation(type: AppRoutes.typeMovie));
    await tester.pumpAndSettle();

    expect(card(1), findsOneWidget);
    expect(card(2), findsOneWidget);
    expect(card(3), findsNothing);
  });

  testWidgets('TC26: home header has the section links', (tester) async {
    await pumpAt(tester, AppRoutes.home);

    expect(find.byKey(const Key('nav_link_series')), findsOneWidget);
  });

  testWidgets('TC193: at 360 px only home, catalog and title pages show the '
      'bottom bar', (tester) async {
    const mobile = Size(360, 800);
    final bottomNav = find.byKey(const Key('bottom_nav'));

    await pumpAt(tester, AppRoutes.home, size: mobile);
    expect(bottomNav, findsOneWidget);

    for (final path in [AppRoutes.login, AppRoutes.about, '/no-such-page']) {
      await pumpAt(tester, path, size: mobile);
      expect(bottomNav, findsNothing, reason: path);
    }

    for (final (path, pageKey) in const [
      (AppRoutes.subscriptions, 'coming_soon_subscriptions'),
      ('/watch/1', 'player_page'),
    ]) {
      await pumpAt(
        tester,
        path,
        size: mobile,
        repository: FakeAuthRepository(user: user),
      );
      expect(find.byKey(Key(pageKey)), findsOneWidget);
      expect(bottomNav, findsNothing, reason: path);
    }
  });

  testWidgets('TC29: a guest on /login goes home by tapping the header logo', (
    tester,
  ) async {
    await pumpAt(tester, AppRoutes.login);

    await tester.tap(find.byKey(const Key('home_logo_link')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home_page')), findsOneWidget);
    expect(currentLocation(tester), AppRoutes.home);
  });

  FakeTitleDetailsRepository runningSeries() => FakeTitleDetailsRepository(
    result: const TitleDetails(id: 7, type: TitleType.series, title: 'Тьма'),
  );

  testWidgets('7.8-TC18: a subscription made on the series page is shown after '
      'a restart', (tester) async {
    final subscriptions = FakeSubscriptionRepository();
    Future<void> open() => pumpAt(
      tester,
      '/title/7',
      repository: FakeAuthRepository(user: user),
      titleDetails: runningSeries(),
      subscriptions: subscriptions,
    );
    await open();

    await tester.tap(find.text(SubscriptionStrings.subscribe));
    await tester.pumpAndSettle();
    expect(find.text(SubscriptionStrings.subscribed), findsOneWidget);

    await open();
    expect(find.text(SubscriptionStrings.subscribed), findsOneWidget);
  });

  testWidgets('7.8-TC19: sign-out and a user switch reload the subscription '
      'state', (tester) async {
    final auth = FakeAuthRepository(user: user);
    final subscriptions = FakeSubscriptionRepository(subscribed: {7});
    await pumpAt(
      tester,
      '/title/7',
      repository: auth,
      titleDetails: runningSeries(),
      subscriptions: subscriptions,
    );
    expect(find.text(SubscriptionStrings.subscribed), findsOneWidget);
    expect(subscriptions.calls, ['isSubscribed(7)']);

    auth.emit(null);
    await tester.pumpAndSettle();
    expect(find.text(SubscriptionStrings.subscribe), findsOneWidget);
    expect(subscriptions.calls, ['isSubscribed(7)']);

    auth.emit(other);
    await tester.pumpAndSettle();
    expect(find.text(SubscriptionStrings.subscribed), findsOneWidget);
    expect(subscriptions.calls, ['isSubscribed(7)', 'isSubscribed(7)']);
  });
}
