import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/tmdb_image_url.dart';
import 'package:flutter/widgets.dart';

class TitleBackdrop extends StatelessWidget {
  const TitleBackdrop({required this._path, super.key});

  static const Widget fallback = ColoredBox(
    key: Key('title_backdrop_fallback'),
    color: AppColors.header,
  );

  final String _path;

  @override
  Widget build(BuildContext context) {
    final url = TmdbImageUrl.build(
      _path,
      TmdbImageKind.backdrop,
      context.screenSize,
      MediaQuery.devicePixelRatioOf(context),
    );
    if (url == null) return fallback;
    return Image.network(
      url,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
          wasSynchronouslyLoaded || frame != null ? child : fallback,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}
