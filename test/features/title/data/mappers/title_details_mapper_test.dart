import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/data/mappers/title_details_mapper.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mapper = TitleDetailsMapper();

  Map<String, dynamic> row([Map<String, dynamic> overrides = const {}]) => {
    'id': 7,
    'type': 'series',
    'title': 'Тьма',
    'original_title': 'Dark',
    'overview': 'Пропажа детей в маленьком городе.',
    'poster_path': '/poster.jpg',
    'backdrop_path': '/backdrop.jpg',
    'year': 2017,
    'rating': 8,
    'genres': [
      {'id': 53, 'name': 'Триллер'},
      {'id': 18, 'name': 'Драма'},
    ],
    ...overrides,
  };

  test('TC1: a full row maps every field, rating to double and genres '
      'sorted by name', () {
    expect(
      mapper.fromRow(row()),
      const TitleDetails(
        id: 7,
        type: TitleType.series,
        title: 'Тьма',
        originalTitle: 'Dark',
        overview: 'Пропажа детей в маленьком городе.',
        posterPath: '/poster.jpg',
        backdropPath: '/backdrop.jpg',
        year: 2017,
        rating: 8,
        genres: ['Драма', 'Триллер'],
      ),
    );
  });

  for (final genres in [<Object?>[], null]) {
    test('TC2: null optional fields and genres $genres map to null / '
        'empty', () {
      final details = mapper.fromRow(
        row({
          'type': 'movie',
          'original_title': null,
          'overview': null,
          'poster_path': null,
          'backdrop_path': null,
          'year': null,
          'rating': null,
          'genres': genres,
        }),
      );

      expect(
        details,
        const TitleDetails(id: 7, type: TitleType.movie, title: 'Тьма'),
      );
    });
  }

  test('TC2a: rating 0 maps to null', () {
    expect(mapper.fromRow(row({'rating': 0})).rating, isNull);
  });

  test('TC3: blank overview and original title equal to the title map to '
      'null', () {
    final details = mapper.fromRow(
      row({'title': ' Тьма ', 'original_title': 'Тьма  ', 'overview': '  '}),
    );

    expect(details.title, 'Тьма');
    expect(details.originalTitle, isNull);
    expect(details.overview, isNull);
  });

  for (final (name, overrides) in <(String, Map<String, dynamic>)>[
    ('unknown type', {'type': 'cartoon'}),
    ('missing title', {'title': null}),
    ('numeric title', {'title': 5}),
    ('string rating', {'rating': '8'}),
    ('string genres', {'genres': 'x'}),
    (
      'non-object genre',
      {
        'genres': [5],
      },
    ),
    (
      'numeric genre name',
      {
        'genres': [
          {'id': 1, 'name': 1},
        ],
      },
    ),
  ]) {
    test('TC4: a malformed row is rejected with FormatException ($name)', () {
      expect(() => mapper.fromRow(row(overrides)), throwsFormatException);
    });
  }
}
