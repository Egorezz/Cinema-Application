import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/tmdb_image_url.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC1: sizeFor matches the table for all kinds and screens', () {
    const expected = {
      TmdbImageKind.poster: [
        TmdbImageSize.w185,
        TmdbImageSize.w342,
        TmdbImageSize.w342,
      ],
      TmdbImageKind.still: [
        TmdbImageSize.w342,
        TmdbImageSize.w342,
        TmdbImageSize.w342,
      ],
      TmdbImageKind.backdrop: [
        TmdbImageSize.w780,
        TmdbImageSize.w780,
        TmdbImageSize.w1280,
      ],
    };
    for (final kind in TmdbImageKind.values) {
      for (final screen in ScreenSize.values) {
        expect(
          TmdbImageUrl.sizeFor(kind, screen, 1),
          expected[kind]![screen.index],
          reason: '$kind $screen',
        );
      }
    }
  });

  test('TC2: never original on mobile', () {
    for (final kind in TmdbImageKind.values) {
      for (final dpr in [1.0, 2.0, 3.0]) {
        final url = TmdbImageUrl.build('/a.jpg', kind, ScreenSize.mobile, dpr);
        expect(url, isNotNull, reason: '$kind $dpr');
        expect(url, isNot(contains('/original/')), reason: '$kind $dpr');
      }
    }
  });

  test('TC3: build normalizes the path and rejects missing ones', () {
    const url = 'https://image.tmdb.org/t/p/w185/abc.jpg';
    expect(
      TmdbImageUrl.build(
        '/abc.jpg',
        TmdbImageKind.poster,
        ScreenSize.mobile,
        1,
      ),
      url,
    );
    expect(
      TmdbImageUrl.build('abc.jpg', TmdbImageKind.poster, ScreenSize.mobile, 1),
      url,
    );
    expect(
      TmdbImageUrl.build(null, TmdbImageKind.poster, ScreenSize.mobile, 1),
      isNull,
    );
    expect(
      TmdbImageUrl.build('  ', TmdbImageKind.poster, ScreenSize.mobile, 1),
      isNull,
    );
  });

  test('TC3b: build rejects absolute non-TMDB urls', () {
    for (final path in [
      'https://example.com/x.jpg',
      'HTTPS://example.com/x.jpg',
      '//cdn.example.com/x.jpg',
    ]) {
      expect(
        TmdbImageUrl.build(path, TmdbImageKind.backdrop, ScreenSize.desktop, 1),
        isNull,
        reason: path,
      );
    }
  });

  test('TC10: DPR 2 and above steps one size up, below 2 keeps the base', () {
    const stepped = {
      TmdbImageKind.poster: [
        TmdbImageSize.w342,
        TmdbImageSize.w780,
        TmdbImageSize.w780,
      ],
      TmdbImageKind.still: [
        TmdbImageSize.w780,
        TmdbImageSize.w780,
        TmdbImageSize.w780,
      ],
      TmdbImageKind.backdrop: [
        TmdbImageSize.w1280,
        TmdbImageSize.w1280,
        TmdbImageSize.w1280,
      ],
    };
    for (final kind in TmdbImageKind.values) {
      for (final screen in ScreenSize.values) {
        for (final dpr in [2.0, 3.0]) {
          expect(
            TmdbImageUrl.sizeFor(kind, screen, dpr),
            stepped[kind]![screen.index],
            reason: '$kind $screen $dpr',
          );
        }
        expect(
          TmdbImageUrl.sizeFor(kind, screen, 1.99),
          TmdbImageUrl.sizeFor(kind, screen, 1),
          reason: '$kind $screen 1.99',
        );
      }
    }
  });
}
