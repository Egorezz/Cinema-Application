import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/tmdb_image_url.dart';
import 'package:cinema_app/core/ui/widgets/poster_placeholder.dart';
import 'package:cinema_app/core/ui/widgets/skeleton.dart';
import 'package:material_ui/material_ui.dart';

class TmdbImage extends StatelessWidget {
  const TmdbImage({
    required this._path,
    super.key,
    this._kind = TmdbImageKind.poster,
    this._fit = BoxFit.cover,
  });

  final String? _path;
  final TmdbImageKind _kind;
  final BoxFit _fit;

  @override
  Widget build(BuildContext context) {
    final url = TmdbImageUrl.build(
      _path,
      _kind,
      context.screenSize,
      MediaQuery.devicePixelRatioOf(context),
    );
    if (url == null) return const PosterPlaceholder();
    return Image.network(
      url,
      fit: _fit,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
          wasSynchronouslyLoaded || frame != null
          ? child
          : const Skeleton(borderRadius: 0),
      errorBuilder: (context, error, stackTrace) => const PosterPlaceholder(),
    );
  }
}
