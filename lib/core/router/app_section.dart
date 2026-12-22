import 'package:cinema_app/core/router/app_routes.dart';

enum AppSection {
  home,
  movies,
  series;

  String get location => switch (this) {
    AppSection.home => AppRoutes.home,
    AppSection.movies => AppRoutes.titlesLocation(type: AppRoutes.typeMovie),
    AppSection.series => AppRoutes.titlesLocation(type: AppRoutes.typeSeries),
  };

  static AppSection? fromUri(Uri uri) {
    if (uri.path == AppRoutes.home) return AppSection.home;
    if (uri.path != AppRoutes.titles) return null;
    return switch (uri.queryParameters[AppRoutes.typeParam]) {
      AppRoutes.typeMovie => AppSection.movies,
      AppRoutes.typeSeries => AppSection.series,
      _ => null,
    };
  }
}
