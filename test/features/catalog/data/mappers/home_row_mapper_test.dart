import 'package:cinema_app/features/catalog/data/mappers/home_row_mapper.dart';
import 'package:cinema_app/features/catalog/domain/entities/catalog_genre.dart';
import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/new_episode.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mapper = HomeRowMapper();

  test('TC1: maps RPC rows to entities and drops unresumable series', () {
    final continueRows = <dynamic>[
      <String, dynamic>{
        'title_id': 1,
        'title_type': 'series',
        'title': 'Сериал',
        'poster_path': '/s.jpg',
        'backdrop_path': null,
        'episode_id': 12,
        'season_number': 1,
        'episode_number': 3,
        'episode_name': 'Пилот',
        'position_sec': 95,
        'duration_sec': 600,
      },
      <String, dynamic>{
        'title_id': 3,
        'title_type': 'movie',
        'title': 'Фильм',
        'poster_path': null,
        'episode_id': null,
        'season_number': null,
        'episode_number': null,
        'position_sec': 40.0,
      },
      <String, dynamic>{
        'title_id': 4,
        'title_type': 'series',
        'title': 'Без эпизода',
        'poster_path': null,
        'episode_id': null,
        'season_number': null,
        'episode_number': null,
        'position_sec': 10,
      },
    ];

    expect(mapper.continueWatching(continueRows), const [
      ContinueWatchingItem(
        titleId: 1,
        type: TitleType.series,
        title: 'Сериал',
        posterPath: '/s.jpg',
        episodeId: 12,
        seasonNumber: 1,
        episodeNumber: 3,
        positionSec: 95,
      ),
      ContinueWatchingItem(
        titleId: 3,
        type: TitleType.movie,
        title: 'Фильм',
        positionSec: 40,
      ),
    ]);

    expect(
      mapper.newEpisodes(<dynamic>[
        <String, dynamic>{
          'episode_id': 7,
          'title_id': 2,
          'title': 'Новый',
          'poster_path': '/n.jpg',
          'season_number': 2,
          'episode_number': 5,
          'air_date': '2026-12-01',
        },
      ]),
      const [
        NewEpisode(
          episodeId: 7,
          titleId: 2,
          title: 'Новый',
          posterPath: '/n.jpg',
          seasonNumber: 2,
          episodeNumber: 5,
        ),
      ],
    );

    expect(
      mapper.popularTitles(<dynamic>[
        <String, dynamic>{
          'id': 9,
          'type': 'movie',
          'title': 'Популярный',
          'poster_path': null,
          'year': null,
          'rating': 8.1,
        },
      ]),
      const [HomeTitle(id: 9, type: TitleType.movie, title: 'Популярный')],
    );

    expect(
      mapper.genres(<dynamic>[
        <String, dynamic>{'id': 16, 'name': 'Мультфильм', 'title_count': 3},
      ]),
      const [CatalogGenre(id: 16, name: 'Мультфильм')],
    );

    expect(
      () => mapper.popularTitles(<dynamic>[
        <String, dynamic>{'id': 1, 'type': 'cartoon', 'title': 'X'},
      ]),
      throwsFormatException,
    );
  });

  test(
    'TC19: a row with a null title or a non-numeric id is a FormatException',
    () {
      const mapper = HomeRowMapper();
      expect(
        () => mapper.popularTitles(<dynamic>[
          <String, dynamic>{'id': 1, 'type': 'movie', 'title': null},
        ]),
        throwsFormatException,
      );
      expect(
        () => mapper.genres(<dynamic>[
          <String, dynamic>{'id': 'x', 'name': 'Драма'},
        ]),
        throwsFormatException,
      );
    },
  );
}
