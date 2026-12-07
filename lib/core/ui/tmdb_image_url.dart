import 'package:cinema_app/core/ui/breakpoints.dart';

enum TmdbImageKind { poster, still, backdrop }

enum TmdbImageSize { w185, w342, w780, w1280 }

abstract final class TmdbImageUrl {
  static const baseUrl = 'https://image.tmdb.org/t/p/';

  static const _highDensityRatio = 2.0;

  static TmdbImageSize sizeFor(
    TmdbImageKind kind,
    ScreenSize screen,
    double devicePixelRatio,
  ) {
    final base = _baseSizeFor(kind, screen);
    if (devicePixelRatio < _highDensityRatio) return base;
    final stepped = base.index + 1;
    return TmdbImageSize.values[stepped.clamp(
      0,
      TmdbImageSize.values.length - 1,
    )];
  }

  static TmdbImageSize _baseSizeFor(TmdbImageKind kind, ScreenSize screen) {
    return switch (kind) {
      TmdbImageKind.poster => switch (screen) {
        ScreenSize.mobile => TmdbImageSize.w185,
        ScreenSize.tablet || ScreenSize.desktop => TmdbImageSize.w342,
      },
      TmdbImageKind.still => TmdbImageSize.w342,
      TmdbImageKind.backdrop => switch (screen) {
        ScreenSize.mobile || ScreenSize.tablet => TmdbImageSize.w780,
        ScreenSize.desktop => TmdbImageSize.w1280,
      },
    };
  }

  static String? build(
    String? path,
    TmdbImageKind kind,
    ScreenSize screen,
    double devicePixelRatio,
  ) {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.startsWith('//') || Uri.tryParse(trimmed)?.hasScheme == true) {
      return null;
    }
    final normalized = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    final size = sizeFor(kind, screen, devicePixelRatio);
    return '$baseUrl${size.name}$normalized';
  }
}
