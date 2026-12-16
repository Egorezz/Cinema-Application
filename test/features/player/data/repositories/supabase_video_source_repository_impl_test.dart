import 'dart:async';

import 'package:cinema_app/features/player/data/repositories/supabase_video_source_repository_impl.dart';
import 'package:cinema_app/features/player/domain/entities/player_target.dart';
import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _MockSupabaseClient extends Mock implements sb.SupabaseClient;

class _FakeRpcBuilder<T> extends Fake implements sb.PostgrestFilterBuilder<T> {
  _FakeRpcBuilder(this._result);

  final Future<T> Function() _result;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(T value) onValue, {
    Function? onError,
  }) => _result().then(onValue, onError: onError);
}

void main() {
  late _MockSupabaseClient client;
  late SupabaseVideoSourceRepositoryImpl repository;

  setUp(() {
    client = _MockSupabaseClient();
    repository = SupabaseVideoSourceRepositoryImpl(client);
  });

  void stubRpc(Future<List<dynamic>> Function() result) =>
      when(() => client.rpc<List<dynamic>>(any(), params: any(named: 'params')))
          .thenAnswer((_) => _FakeRpcBuilder(result));

  Map<String, dynamic>? lastParams() =>
      verify(
            () => client.rpc<List<dynamic>>(
              'get_video_sources',
              params: captureAny(named: 'params'),
            ),
          ).captured.single
          as Map<String, dynamic>?;

  test('TC1: sources calls get_video_sources with the target id and keeps '
      'the returned order', () async {
    stubRpc(
      () async => <dynamic>[
        <String, dynamic>{
          'id': 11,
          'url': 'https://cdn.example.com/a.m3u8',
          'format': 'hls',
          'quality': '1080p',
          'language': null,
          'priority': 0,
        },
        <String, dynamic>{
          'id': 12,
          'url': 'https://cdn.example.com/b.mp4',
          'format': 'mp4',
          'quality': null,
          'language': 'ru',
          'priority': 1,
        },
      ],
    );

    final episodeSources = await repository.sources(const EpisodeTarget(7));
    expect(lastParams(), {'p_episode_id': 7});
    expect(episodeSources, [
      VideoSource(
        id: 11,
        url: Uri.parse('https://cdn.example.com/a.m3u8'),
        format: VideoFormat.hls,
      ),
      VideoSource(
        id: 12,
        url: Uri.parse('https://cdn.example.com/b.mp4'),
        format: VideoFormat.mp4,
      ),
    ]);

    await repository.sources(const MovieTarget(3));
    expect(lastParams(), {'p_title_id': 3});
  });

  test(
    'TC2: a PostgrestException or a malformed response maps to '
    'PlayerUnknownFailure, a transport error to PlayerNetworkFailure',
    () async {
      stubRpc(
        () => Future.error(const sb.PostgrestException(message: 'denied')),
      );
      await expectLater(
        repository.sources(const EpisodeTarget(1)),
        throwsA(isA<PlayerUnknownFailure>()),
      );

      stubRpc(() => Future.error(TypeError()));
      await expectLater(
        repository.sources(const EpisodeTarget(1)),
        throwsA(isA<PlayerUnknownFailure>()),
      );

      stubRpc(() => Future.error(Exception('offline')));
      await expectLater(
        repository.sources(const EpisodeTarget(1)),
        throwsA(isA<PlayerNetworkFailure>()),
      );
    },
  );
}
