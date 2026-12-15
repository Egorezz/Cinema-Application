import 'dart:async';

import 'package:cinema_app/features/catalog/data/repositories/supabase_titles_repository_impl.dart';
import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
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

  final Future<sb.PostgrestList> Function() _result;
  final List<String> calls = [];

  @override
  sb.PostgrestFilterBuilder<sb.PostgrestList> eq(String column, Object value) {
    calls.add('eq($column, $value)');
    return this;
  }

  @override
  sb.PostgrestTransformBuilder<sb.PostgrestList> order(
    String column, {
    bool ascending = false,
    bool nullsFirst = false,
    String? referencedTable,
  }) {
    calls.add('order($column, ascending: $ascending, nullsFirst: $nullsFirst)');
    return this;
  }

  @override
  sb.PostgrestTransformBuilder<sb.PostgrestList> range(
    int from,
    int to, {
    String? referencedTable,
  }) {
    calls.add('range($from, $to)');
    return this;
  }

  @override
  Future<R> then<R>(
    FutureOr<R> Function(sb.PostgrestList value) onValue, {
    Function? onError,
  }) => _result().then(onValue, onError: onError);
}

void main() {
  late _MockSupabaseClient client;
  late SupabaseTitlesRepositoryImpl repository;

  setUp(() {
    client = _MockSupabaseClient();
    repository = SupabaseTitlesRepositoryImpl(client);
  });

  List<String> stubTitles(Future<sb.PostgrestList> Function() result) {
    final builder = _RecordingFilterBuilder(result);
    when(() => client.from('titles'))
        .thenAnswer((_) => _FakeQueryBuilder(builder));
    return builder.calls;
  }

  const orderCalls = [
    'order(rating, ascending: false, nullsFirst: false)',
    'order(year, ascending: false, nullsFirst: false)',
    'order(id, ascending: false, nullsFirst: false)',
  ];

  test('TC1: page(offset 24, series) selects published series ordered by '
      'rating, year, id and maps the rows', () async {
    final calls = stubTitles(
      () async => [
        {
          'id': 5,
          'type': 'series',
          'title': 'Сериал',
          'poster_path': '/p.jpg',
          'year': 2020,
        },
        {
          'id': 4,
          'type': 'series',
          'title': 'Без постера',
          'poster_path': null,
          'year': null,
        },
      ],
    );

    final titles = await repository.page(
      offset: 24,
      limit: 24,
      type: TitleType.series,
    );

    expect(calls, [
      'select(id, type, title, poster_path, year)',
      'eq(is_published, true)',
      'eq(type, series)',
      ...orderCalls,
      'range(24, 47)',
    ]);
    expect(titles, const [
      HomeTitle(
        id: 5,
        type: TitleType.series,
        title: 'Сериал',
        posterPath: '/p.jpg',
        year: 2020,
      ),
      HomeTitle(id: 4, type: TitleType.series, title: 'Без постера'),
    ]);
  });

  test('TC2: page(offset 0) without a type applies no type filter', () async {
    final calls = stubTitles(() async => []);

    await repository.page(offset: 0, limit: 24);

    expect(calls, [
      'select(id, type, title, poster_path, year)',
      'eq(is_published, true)',
      ...orderCalls,
      'range(0, 23)',
    ]);
  });

  test('TC3: PostgrestException maps to CatalogUnknownFailure, a transport '
      'error to CatalogNetworkFailure', () async {
    stubTitles(
      () async =>
          throw const sb.PostgrestException(message: 'x', code: '42P01'),
    );
    await expectLater(
      repository.page(offset: 0, limit: 24),
      throwsA(isA<CatalogUnknownFailure>()),
    );

    stubTitles(() async => throw Exception('XMLHttpRequest error'));
    await expectLater(
      repository.page(offset: 0, limit: 24),
      throwsA(isA<CatalogNetworkFailure>()),
    );
  });
}
