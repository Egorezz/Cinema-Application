import 'package:cinema_app/core/ui/tmdb_image_url.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

class TitleBackdrop extends StatelessWidget {
  const TitleBackdrop({required this._path, super.key});

  final String _path;

  @override
  Widget build(BuildContext context) {
    return TmdbImage(path: _path, kind: TmdbImageKind.backdrop);
  }
}
