import 'dart:async';

import 'package:cinema_app/app/route_guard.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/coming_soon_page.dart';
import 'package:cinema_app/core/ui/not_found_page.dart';
import 'package:cinema_app/core/ui/showcase/ui_kit_page.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/about/presentation/about/ui/about_page.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_session.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/ui/forgot_password_page.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_cubit.dart';
import 'package:cinema_app/features/auth/presentation/login/ui/login_page.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_cubit.dart';
import 'package:cinema_app/features/auth/presentation/register/ui/register_page.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/ui/reset_password_page.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_cubit.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/home_page.dart';
import 'package:cinema_app/features/catalog/presentation/titles/bloc/titles_cubit.dart';
import 'package:cinema_app/features/catalog/presentation/titles/ui/titles_page.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/episode_picker_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/player_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/ui/player_page.dart';
import 'package:cinema_app/features/player/presentation/player/ui/widgets/widgets.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/bloc/subscription/subscription_cubit.dart';
import 'package:cinema_app/features/subscriptions/presentation/shared/ui/widgets/widgets.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/episodes_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_share_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_cubit.dart';
import 'package:cinema_app/features/title/presentation/title/ui/title_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

class AppRouter {
  const AppRouter(this._locator);

  static final _canonicalTitleId = RegExp(r'^[1-9]\d*$');

  final GetIt _locator;

  GoRouter build({String initialLocation = AppRoutes.home}) {
    final guard = RouteGuard(_locator<GetCurrentSession>());
    return GoRouter(
      initialLocation: initialLocation,
      redirect: (context, state) => guard.holdRecovery(state.uri),
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => BlocProvider(
            create: (_) {
              final cubit = _locator<HomeCubit>();
              unawaited(cubit.load());
              return cubit;
            },
            child: BlocListener<AuthCubit, AuthState>(
              listenWhen: (previous, current) =>
                  previous.status != current.status ||
                  previous.user?.id != current.user?.id,
              listener: (context, _) =>
                  context.read<HomeCubit>().refreshContinueWatching(),
              child: const HomePage(
                headerActions: [SearchHeaderAction(), AuthHeaderAction()],
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.titles,
          builder: (context, state) {
            final type =
                switch (state.uri.queryParameters[AppRoutes.typeParam]) {
                  AppRoutes.typeMovie => TitleType.movie,
                  AppRoutes.typeSeries => TitleType.series,
                  _ => null,
                };
            return BlocProvider(
              key: ValueKey('titles_${type?.name ?? 'all'}'),
              create: (_) {
                final cubit = _locator<TitlesCubit>();
                unawaited(cubit.load(type: type));
                return cubit;
              },
              child: TitlesPage(
                type: type,
                headerActions: const [SearchHeaderAction(), AuthHeaderAction()],
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.title,
          builder: (context, state) {
            final rawId = state.pathParameters['id'] ?? '';
            final id = _canonicalTitleId.hasMatch(rawId)
                ? int.tryParse(rawId)
                : null;
            if (id == null) {
              return NotFoundPage(path: state.uri.toString());
            }
            final season = int.tryParse(
              state.uri.queryParameters[AppRoutes.seasonParam] ?? '',
            );
            return BlocProvider(
              key: ValueKey('title_$id'),
              create: (_) {
                final cubit = _locator<TitleCubit>(param1: id);
                unawaited(cubit.load());
                return cubit;
              },
              child: BlocProvider(
                create: (_) => _locator<TitleShareCubit>(),
                child: BlocSelector<AuthCubit, AuthState, String?>(
                  selector: (state) => state.user?.id,
                  builder: (context, viewerId) => TitlePage(
                    episodesCubitFactory: (titleId, seasonNumber) =>
                        _locator<EpisodesCubit>(
                          param1: titleId,
                          param2: seasonNumber,
                        ),
                    watchButtonCubitFactory: (titleId, type) =>
                        _locator<WatchButtonCubit>(
                          param1: titleId,
                          param2: type,
                        ),
                    seriesActionBuilder: (details) => SubscriptionAction(
                      titleId: details.id,
                      isEnded: details.isEnded,
                      viewerId: viewerId,
                      cubitFactory: (titleId) =>
                          _locator<SubscriptionCubit>(param1: titleId),
                    ),
                    viewerId: viewerId,
                    selectedSeason: season,
                    headerActions: const [
                      SearchHeaderAction(),
                      AuthHeaderAction(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.about,
          builder: (context, state) => const AboutPage(
            headerActions: [SearchHeaderAction(), AuthHeaderAction()],
          ),
        ),
        GoRoute(
          path: AppRoutes.login,
          redirect: (context, state) => guard.leaveAuthPage(state.uri),
          builder: (context, state) => BlocProvider(
            create: (_) => _locator<LoginCubit>(),
            child: const LoginPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.register,
          redirect: (context, state) => guard.leaveAuthPage(state.uri),
          builder: (context, state) => BlocProvider(
            create: (_) => _locator<RegisterCubit>(),
            child: const RegisterPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (context, state) => BlocProvider(
            create: (_) => _locator<ForgotPasswordCubit>(),
            child: const ForgotPasswordPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.resetPassword,
          builder: (context, state) => BlocProvider(
            create: (_) => _locator<ResetPasswordCubit>(),
            child: const ResetPasswordPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.watchMovie,
          redirect: (context, state) => guard.requireSignIn(state.uri),
          builder: (context, state) => _player(
            state,
            int.tryParse(state.pathParameters['titleId'] ?? ''),
            MovieTarget.new,
          ),
        ),
        GoRoute(
          path: AppRoutes.watchEpisode,
          redirect: (context, state) => guard.requireSignIn(state.uri),
          builder: (context, state) => _player(
            state,
            int.tryParse(state.pathParameters['episodeId'] ?? ''),
            EpisodeTarget.new,
          ),
        ),
        GoRoute(
          path: AppRoutes.subscriptions,
          redirect: (context, state) => guard.requireSignIn(state.uri),
          builder: (context, state) => const ComingSoonPage(
            key: Key('coming_soon_subscriptions'),
            title: AppStrings.subscriptionsTitle,
          ),
        ),
        GoRoute(
          path: AppRoutes.profile,
          redirect: (context, state) => guard.requireSignIn(state.uri),
          builder: (context, state) => const ComingSoonPage(
            key: Key('coming_soon_profile'),
            title: AppStrings.profileTitle,
          ),
        ),
        GoRoute(
          path: AppRoutes.search,
          builder: (context, state) => const ComingSoonPage(
            key: Key('coming_soon_search'),
            title: AppStrings.searchTitle,
          ),
        ),
        GoRoute(
          path: AppRoutes.admin,
          redirect: (context, state) => guard.requireAdmin(state.uri),
          builder: (context, state) => const ComingSoonPage(
            key: Key('coming_soon_admin'),
            title: AppStrings.adminTitle,
          ),
        ),
        if (kDebugMode)
          GoRoute(
            path: AppRoutes.uiKit,
            builder: (context, state) => const UiKitPage(),
          ),
      ],
      errorBuilder: (context, state) =>
          NotFoundPage(path: state.uri.toString()),
    );
  }

  Widget _player(
    GoRouterState state,
    int? id,
    PlayerTarget Function(int id) target,
  ) {
    if (id == null) return NotFoundPage(path: state.uri.toString());
    final startAt = AppRoutes.startAtOf(state.uri.queryParameters);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) {
            final cubit = _locator<PlayerCubit>(param1: target(id));
            unawaited(cubit.load(startAt: startAt));
            return cubit;
          },
        ),
        BlocProvider(create: (_) => _locator<EpisodePickerCubit>()),
        BlocProvider(create: (_) => _locator<SeekPreviewCubit>()),
      ],
      child: PlayerTargetSync(
        target: target(id),
        startAt: startAt,
        child: const PlayerPage(),
      ),
    );
  }
}
