import 'dart:async';

import 'package:cinema_app/features/player/data/repositories/supabase_watch_progress_repository_impl.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/watch_progress.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _MockSupabaseClient extends Mock implements sb.SupabaseClient;

class _FakeQueryBuilder extends Fake implements sb.SupabaseQueryBuilder {
  _FakeQueryBuilder(this._calls, this._selectResult);

  final List<String> _calls;
  final Future<sb.PostgrestMap?> Function() _selectResult;
  final List<Map<String, Object?>> upserts = [];

  @override
  sb.PostgrestFilterBuilder<sb.PostgrestList> select([String columns = '*']) {
    _calls.add('select($columns)');
    return _RecordingFilterBuilder(_calls, _selectResult);
  }

  @override
  sb.PostgrestFilterBuilder<dynamic> upsert(
    Object values, {
    String? onConflict,
    bool ignoreDuplicates = false,
    bool defaultToNull = true,
  }) {
    _calls.add('upsert(onConflict: $onConflict)');
    upserts.add(values as Map<String, Object?>);
    return _AwaitableBuilder<dynamic>(() async => null);
  }
}

class _RecordingFilterBuilder extends Fake
    implements sb.PostgrestFilterBuilder<sb.PostgrestList> {
  _RecordingFilterBuilder(this._calls, this._result);

  final List<String> _calls;
  final Future<sb.PostgrestMap?> Function() _result;

  @override
  sb.PostgrestFilterBuilder<sb.PostgrestList> eq(String column, Object value) {
    _calls.add('eq($column, $value)');
    return this;
  }

  @override
  sb.PostgrestTransformBuilder<sb.PostgrestMap?> maybeSingle() {
    _calls.add('maybeSingle()');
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

class _AwaitableBuilder<T> extends Fake
    implements sb.PostgrestFilterBuilder<T> {
  _AwaitableBuilder(this._result);

  final Future<T> Function() _result;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(T value) onValue, {
    Function? onError,
  }) => _result().then(onValue, onError: onError);
}

void main() {
  late _MockSupabaseClient client;
  late SupabaseWatchProgressRepositoryImpl repository;
  late List<String> calls;

  setUp(() {
    client = _MockSupabaseClient();
    repository = SupabaseWatchProgressRepositoryImpl(client);
    calls = [];
  });

  List<Map<String, Object?>> stubTable([
    Future<sb.PostgrestMap?> Function()? selectResult,
  ]) {
    final builder = _FakeQueryBuilder(calls, selectResult ?? () async => null);
    when(() => client.from('watch_progress')).thenAnswer((_) => builder);
    return builder.upserts;
  }

  test('TC2: progress selects by episode_id or title_id, no row is null, '
      'a transport error is a PlayerFailure', () async {
    stubTable(
      () async => {
        'position_sec': 120,
        'duration_sec': 600,
        'is_finished': false,
      },
    );

    expect(
      await repository.progress(const EpisodeTarget(5)),
      const WatchProgress(
        position: Duration(minutes: 2),
        duration: Duration(minutes: 10),
        isFinished: false,
      ),
    );
    expect(calls, [
      'select(position_sec, duration_sec, is_finished)',
      'eq(episode_id, 5)',
      'maybeSingle()',
    ]);

    calls.clear();
    stubTable();

    expect(await repository.progress(const MovieTarget(7)), isNull);
    expect(calls, contains('eq(title_id, 7)'));

    stubTable(() => Future.error(Exception('offline')));

    await expectLater(
      repository.progress(const MovieTarget(7)),
      throwsA(isA<PlayerFailure>()),
    );
  });

  test('TC3: save upserts the position by episode or movie, adds '
      'is_finished only when marking finished', () async {
    final upserts = stubTable();

    await repository.save(
      const EpisodeTarget(5),
      positionSec: 20,
      durationSec: 600,
      markFinished: false,
    );
    await repository.save(
      const MovieTarget(7),
      positionSec: 540,
      durationSec: 600,
      markFinished: true,
    );

    expect(calls, [
      'upsert(onConflict: user_id,episode_id)',
      'upsert(onConflict: user_id,title_id)',
    ]);
    expect(upserts, [
      {'episode_id': 5, 'position_sec': 20, 'duration_sec': 600},
      {
        'title_id': 7,
        'position_sec': 540,
        'duration_sec': 600,
        'is_finished': true,
      },
    ]);
  });
}
