import 'dart:async';

import 'package:cinema_app/features/subscriptions/data/repositories/supabase_subscription_repository_impl.dart';
import 'package:cinema_app/features/subscriptions/domain/failures/subscription_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _MockSupabaseClient extends Mock implements sb.SupabaseClient;

class _FakeQueryBuilder extends Fake implements sb.SupabaseQueryBuilder {
  _FakeQueryBuilder(this._calls, this._result);

  final List<String> _calls;
  final Future<sb.PostgrestMap?> Function() _result;
  final List<Object> upserts = [];

  @override
  sb.PostgrestFilterBuilder<sb.PostgrestList> select([String columns = '*']) {
    _calls.add('select($columns)');
    return _RecordingFilterBuilder<sb.PostgrestList>(_calls, _result);
  }

  @override
  sb.PostgrestFilterBuilder<dynamic> upsert(
    Object values, {
    String? onConflict,
    bool ignoreDuplicates = false,
    bool defaultToNull = true,
  }) {
    _calls.add(
      'upsert(onConflict: $onConflict, ignoreDuplicates: $ignoreDuplicates)',
    );
    upserts.add(values);
    return _RecordingFilterBuilder<dynamic>(_calls, _result);
  }

  @override
  sb.PostgrestFilterBuilder<dynamic> delete() {
    _calls.add('delete()');
    return _RecordingFilterBuilder<dynamic>(_calls, _result);
  }
}

class _RecordingFilterBuilder<T> extends Fake
    implements sb.PostgrestFilterBuilder<T> {
  _RecordingFilterBuilder(this._calls, this._result);

  final List<String> _calls;
  final Future<sb.PostgrestMap?> Function() _result;

  @override
  sb.PostgrestFilterBuilder<T> eq(String column, Object value) {
    _calls.add('eq($column, $value)');
    return this;
  }

  @override
  sb.PostgrestTransformBuilder<sb.PostgrestMap?> maybeSingle() {
    _calls.add('maybeSingle()');
    return _MaybeSingleBuilder(_result);
  }

  @override
  Future<R> then<R>(
    FutureOr<R> Function(T value) onValue, {
    Function? onError,
  }) => _result().then((value) => onValue(value as T), onError: onError);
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
  late SupabaseSubscriptionRepositoryImpl repository;
  late List<String> calls;

  setUp(() {
    client = _MockSupabaseClient();
    repository = SupabaseSubscriptionRepositoryImpl(client);
    calls = [];
  });

  List<Object> stubTable([Future<sb.PostgrestMap?> Function()? result]) {
    final builder = _FakeQueryBuilder(calls, result ?? () async => null);
    when(() => client.from('subscriptions')).thenAnswer((_) => builder);
    return builder.upserts;
  }

  test('7.8-TC1: isSubscribed is true when the own row exists', () async {
    stubTable(() async => {'title_id': 7});

    expect(await repository.isSubscribed(7), isTrue);
    expect(calls, ['select(title_id)', 'eq(title_id, 7)', 'maybeSingle()']);

    stubTable();

    expect(await repository.isSubscribed(7), isFalse);
  });

  test('7.8-TC2: subscribe upserts only the title id and ignores '
      'duplicates', () async {
    final upserts = stubTable();

    await repository.subscribe(7);

    expect(calls, [
      'upsert(onConflict: user_id,title_id, ignoreDuplicates: true)',
    ]);
    expect(upserts, [
      {'title_id': 7},
    ]);
  });

  test('7.8-TC3: unsubscribe deletes the row of the title', () async {
    stubTable();

    await repository.unsubscribe(7);

    expect(calls, ['delete()', 'eq(title_id, 7)']);
  });

  for (final (error, matcher) in <(Exception, Matcher)>[
    (
      const sb.PostgrestException(message: 'x', code: '23503'),
      isA<SubscriptionUnavailableFailure>(),
    ),
    (
      const sb.PostgrestException(message: 'x', code: '42501'),
      isA<SubscriptionUnknownFailure>(),
    ),
    (Exception('offline'), isA<SubscriptionNetworkFailure>()),
  ]) {
    test('7.8-TC4: every method maps $error to a typed failure', () async {
      stubTable(() => Future.error(error));

      await expectLater(repository.isSubscribed(7), throwsA(matcher));
      await expectLater(repository.subscribe(7), throwsA(matcher));
      await expectLater(repository.unsubscribe(7), throwsA(matcher));
    });
  }
}
