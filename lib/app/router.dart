import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/not_found_page.dart';
import 'package:cinema_app/core/ui/showcase/ui_kit_page.dart';
import 'package:cinema_app/features/about/presentation/pages/about_page.dart';
import 'package:cinema_app/features/auth/presentation/pages/login_page.dart';
import 'package:cinema_app/features/auth/presentation/pages/register_page.dart';
import 'package:cinema_app/features/auth/presentation/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/presentation/pages/home_page.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

/// Creates a fresh router; the caller owns it and must dispose it.
GoRouter createRouter({String initialLocation = AppRoutes.home}) {
  return GoRouter(
    initialLocation: initialLocation,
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
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.uiKit,
          builder: (context, state) => const UiKitPage(),
        ),
    ],
    errorBuilder: (context, state) => NotFoundPage(path: state.uri.toString()),
  );
}
