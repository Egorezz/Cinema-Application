import 'dart:async';

import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/data/repositories/supabase_title_details_repository_impl.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _MockSupabaseClient extends Mock implements sb.SupabaseClient;

class _FakeQueryBuilder extends Fake implements sb.SupabaseQueryBuilder {
  _FakeQueryBuilder(this._builder);

  final _RecordingFilterBuilder _builder;

  @override
  sb.PostgrestFilterBuilder<sb.PostgrestList> select([String columns = '*']) {
    _builder.calls.add('select($columns)');
    return _builder;
  }
}

class _RecordingFilterBuilder extends Fake
    implements sb.PostgrestFilterBuilder<sb.PostgrestList> {
  _RecordingFilterBuilder(this._result);

  final Future<sb.PostgrestMap?> Function() _result;
  final List<String> calls = [];

  @override
  sb.PostgrestFilterBuilder<sb.PostgrestList> eq(String column, Object value) {
    calls.add('eq($column, $value)');
    return this;
  }

  @override
  sb.PostgrestTransformBuilder<sb.PostgrestMap?> maybeSingle() {
    calls.add('maybeSingle()');
    return _MaybeSingleBuilder(_result);
  }
}

class _MaybeSingleBuilder extends Fake
    implements sb.PostgrestTransformBuilder<sb.PostgrestMap?> {
  _MaybeSingleBuilder(this._result);

  final Future<sb.PostgrestMap?> Function() _result;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(sb.PostgrestMap? value) onValue, {
    Function? onError,
  }) => _result().then(onValue, onError: onError);
}

void main() {
  late _MockSupabaseClient client;
  late SupabaseTitleDetailsRepositoryImpl repository;

  setUp(() {
    client = _MockSupabaseClient();
    repository = SupabaseTitleDetailsRepositoryImpl(client);
  });

  List<String> stubTitles(Future<sb.PostgrestMap?> Function() result) {
    final builder = _RecordingFilterBuilder(result);
    when(() => client.from('titles'))
        .thenAnswer((_) => _FakeQueryBuilder(builder));
    return builder.calls;
  }

  test('5.3-TC3 (TC5): getById(5) selects the published title with embedded '
      'genres and seasons and maps the row', () async {
    final calls = stubTitles(
      () async => {
        'id': 5,
        'type': 'movie',
        'title': 'Синтел',
        'original_title': 'Sintel',
        'overview': null,
        'poster_path': null,
        'backdrop_path': null,
        'year': 2010,
        'rating': 7.2,
        'genres': [
          {'id': 16, 'name': 'Мультфильм'},
        ],
      },
    );

    final details = await repository.getById(5);

    const select =
        'select(id, type, title, original_title, overview, poster_path, '
        'backdrop_path, year, rating, status, genres(id, name), '
        'seasons(season_number))';
    expect(calls, [
      select,
      'eq(id, 5)',
      'eq(is_published, true)',
      'maybeSingle()',
    ]);
    expect(
      details,
      const TitleDetails(
        id: 5,
        type: TitleType.movie,
        title: 'Синтел',
        originalTitle: 'Sintel',
        year: 2010,
        rating: 7.2,
        genres: ['Мультфильм'],
      ),
    );
  });

  test('TC6: a missing or unpublished title returns null', () async {
    stubTitles(() async => null);

    expect(await repository.getById(5), isNull);
  });

  test('TC7: PostgrestException maps to TitleUnknownFailure', () async {
    stubTitles(
      () async =>
          throw const sb.PostgrestException(message: 'x', code: '42P01'),
    );

    await expectLater(
      repository.getById(5),
      throwsA(isA<TitleUnknownFailure>()),
    );
  });

  test('TC8: a transport error maps to TitleNetworkFailure', () async {
    stubTitles(() async => throw Exception('XMLHttpRequest error'));

    await expectLater(
      repository.getById(5),
      throwsA(isA<TitleNetworkFailure>()),
    );
  });

  test('TC9: a malformed row maps to TitleUnknownFailure', () async {
    stubTitles(() async => {'id': 5, 'type': 'cartoon', 'title': 'X'});

    await expectLater(
      repository.getById(5),
      throwsA(isA<TitleUnknownFailure>()),
    );
  });
}
