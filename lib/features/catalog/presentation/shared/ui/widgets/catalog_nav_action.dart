import 'package:cinema_app/core/l10n/catalog_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class CatalogNavAction extends StatelessWidget {
  const CatalogNavAction({super.key});

  static const _moviesKey = Key('catalog_nav_movies');
  static const _seriesKey = Key('catalog_nav_series');

  void _open(BuildContext context, String type) =>
      context.go(AppRoutes.titlesLocation(type: type));

  @override
  Widget build(BuildContext context) {
    if (context.screenSize == ScreenSize.mobile) {
      return PopupMenuButton<String>(
        key: const Key('catalog_nav_menu'),
        icon: const Icon(Icons.menu),
        tooltip: CatalogStrings.catalogMenu,
        onSelected: (type) => _open(context, type),
        itemBuilder: (context) => const [
          PopupMenuItem(
            key: _moviesKey,
            value: AppRoutes.typeMovie,
            child: Text(CatalogStrings.movies),
          ),
          PopupMenuItem(
            key: _seriesKey,
            value: AppRoutes.typeSeries,
            child: Text(CatalogStrings.series),
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppButton.text(
          key: _moviesKey,
          label: CatalogStrings.movies,
          onPressed: () => _open(context, AppRoutes.typeMovie),
        ),
        AppButton.text(
          key: _seriesKey,
          label: CatalogStrings.series,
          onPressed: () => _open(context, AppRoutes.typeSeries),
        ),
      ],
    );
  }
}
