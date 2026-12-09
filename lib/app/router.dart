import 'package:cinema_app/app/route_guard.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/coming_soon_page.dart';
import 'package:cinema_app/core/ui/not_found_page.dart';
import 'package:cinema_app/core/ui/showcase/ui_kit_page.dart';
import 'package:cinema_app/features/about/presentation/about/ui/about_page.dart';
import 'package:cinema_app/features/auth/domain/repositories/admin_access_repository.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/ui/forgot_password_page.dart';
import 'package:cinema_app/features/auth/presentation/login/ui/login_page.dart';
import 'package:cinema_app/features/auth/presentation/register/ui/register_page.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/ui/reset_password_page.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/home_page.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

GoRouter createRouter({
  required AuthCubit authCubit,
  required Listenable refreshListenable,
  required AdminAccessRepository adminAccess,
  String initialLocation = AppRoutes.home,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (context, state) => guardRedirect(
      location: state.uri,
      isSignedIn: authCubit.state.status == AuthStatus.authenticated,
      isAdmin: adminAccess.isAdmin,
    ),
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) =>
            const HomePage(headerActions: [AuthHeaderAction()]),
      ),
      GoRoute(
        path: AppRoutes.about,
        builder: (context, state) => const AboutPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) => const ResetPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.watchMovie,
        builder: (context, state) => ComingSoonPage(
          key: const Key('coming_soon_watch_movie'),
          title: AppStrings.playerMovieTitle,
          detail: AppStrings.movieDetail(state.pathParameters['titleId'] ?? ''),
        ),
      ),
      GoRoute(
        path: AppRoutes.watchEpisode,
        builder: (context, state) => ComingSoonPage(
          key: const Key('coming_soon_watch_episode'),
          title: AppStrings.playerEpisodeTitle,
          detail: AppStrings.episodeDetail(
            state.pathParameters['episodeId'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.subscriptions,
        builder: (context, state) => const ComingSoonPage(
          key: Key('coming_soon_subscriptions'),
          title: AppStrings.subscriptionsTitle,
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ComingSoonPage(
          key: Key('coming_soon_profile'),
          title: AppStrings.profileTitle,
        ),
      ),
      GoRoute(
        path: AppRoutes.admin,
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
    errorBuilder: (context, state) => NotFoundPage(path: state.uri.toString()),
  );
}
