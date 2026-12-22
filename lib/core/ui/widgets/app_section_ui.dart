import 'package:cinema_app/core/l10n/catalog_strings.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_section.dart';
import 'package:material_ui/material_ui.dart';

extension AppSectionUi on AppSection {
  String get label => switch (this) {
    AppSection.home => AppStrings.homeSection,
    AppSection.movies => CatalogStrings.movies,
    AppSection.series => CatalogStrings.series,
  };

  IconData get icon => switch (this) {
    AppSection.home => Icons.home_outlined,
    AppSection.movies => Icons.movie_outlined,
    AppSection.series => Icons.tv_outlined,
  };

  IconData get activeIcon => switch (this) {
    AppSection.home => Icons.home,
    AppSection.movies => Icons.movie,
    AppSection.series => Icons.tv,
  };
}
