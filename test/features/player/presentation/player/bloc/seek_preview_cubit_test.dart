import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_cubit.dart';
import 'package:cinema_app/features/player/presentation/player/bloc/seek_preview_state.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/fake_player.dart';

void main() {
  const debounce = SeekPreviewCubit.requestDelay;
  const hidden = SeekPreviewState();
  final source = VideoSource(
    id: 1,
    url: Uri.parse('https://cdn.example.com/a.m3u8'),
    format: VideoFormat.hls,
  );
  final other = VideoSource(
    id: 2,
    url: Uri.parse('https://cdn.example.com/b.mp4'),
    format: VideoFormat.mp4,
  );

  late FakeFramePreviewEngine engine;
  late SeekPreviewCubit cubit;

  setUp(() {
    engine = FakeFramePreviewEngine();
    cubit = SeekPreviewCubit(engine: engine);
  });

  tearDown(() => cubit.close());

  Duration at(int seconds) => Duration(seconds: seconds);

  SeekPreviewState stateAt(int seconds, SeekPreviewFrame frame) =>
      SeekPreviewState(position: at(seconds), frame: frame);

  List<Duration> requested() => [
    for (final request in engine.requests) request.position,
  ];

  void answer(FakeAsync async, Duration? shown) {
    engine.requests.last.result.complete(shown);
    async.flushMicrotasks();
  }

  void showReady(FakeAsync async, int seconds) {
    cubit.show(at(seconds));
    async.elapse(debounce);
    answer(async, at(seconds));
    expect(cubit.state, stateAt(seconds, SeekPreviewFrame.ready));
  }

  test('TC222: the source is opened only 120 ms after the first show', () {
    fakeAsync((async) {
      cubit.setSource(source);
      async.elapse(const Duration(seconds: 1));

      expect(engine.opened, isEmpty);

      cubit.show(at(10));
      async.elapse(const Duration(milliseconds: 119));

      expect(engine.opened, isEmpty);

      async.elapse(const Duration(milliseconds: 1));

      expect(engine.opened, [source]);
      expect(requested(), [at(10)]);
    });
  });

  test('TC223: show gives the position with loading at once, then ready', () {
    fakeAsync((async) {
      const position = Duration(milliseconds: 10400);
      cubit
        ..setSource(source)
        ..show(position);

      expect(cubit.state, const SeekPreviewState(position: position));

      async.elapse(debounce);
      answer(async, at(10));

      expect(
        cubit.state,
        const SeekPreviewState(
          position: position,
          frame: SeekPreviewFrame.ready,
        ),
      );
    });
  });

  test('TC224: a fast sweep updates the position and requests only the last '
      'second', () {
    fakeAsync((async) {
      cubit.setSource(source);
      for (var second = 1; second <= 5; second++) {
        cubit.show(at(second));

        expect(cubit.state, stateAt(second, SeekPreviewFrame.loading));

        async.elapse(const Duration(milliseconds: 50));
      }
      async.elapse(debounce);

      expect(requested(), [at(5)]);
    });
  });

  test('TC225: a late frame of the previous position is not shown', () {
    fakeAsync((async) {
      cubit
        ..setSource(source)
        ..show(at(10));
      async.elapse(debounce);
      final first = engine.requests.single.result;
      cubit.show(at(12));
      first.complete(at(10));
      async.flushMicrotasks();

      expect(cubit.state, stateAt(12, SeekPreviewFrame.loading));

      async.elapse(debounce);
      answer(async, at(12));

      expect(cubit.state, stateAt(12, SeekPreviewFrame.ready));
    });
  });

  test('TC226: a frame up to 4 s away is ready, a further one is unavailable '
      'only for its position', () {
    fakeAsync((async) {
      cubit
        ..setSource(source)
        ..show(at(20));
      async.elapse(debounce);
      answer(async, at(16));

      expect(cubit.state, stateAt(20, SeekPreviewFrame.ready));

      cubit.show(at(30));
      async.elapse(debounce);
      answer(async, const Duration(milliseconds: 34100));

      expect(cubit.state, stateAt(30, SeekPreviewFrame.unavailable));

      cubit.show(at(40));
      async.elapse(debounce);

      expect(cubit.state, stateAt(40, SeekPreviewFrame.loading));
      expect(requested(), [at(20), at(30), at(40)]);
    });
  });

  for (final isTimeout in const [false, true]) {
    test('TC227: ${isTimeout ? 'no answer in 10 s' : 'a null answer'} leaves '
        'only the time until the next hover', () {
      fakeAsync((async) {
        cubit
          ..setSource(source)
          ..show(at(10));
        async.elapse(debounce);
        if (isTimeout) {
          async.elapse(SeekPreviewCubit.frameTimeout);
        } else {
          answer(async, null);
        }

        expect(cubit.state, stateAt(10, SeekPreviewFrame.unavailable));
        expect(engine.releaseCalls, 1);

        cubit.show(at(20));
        async.elapse(const Duration(seconds: 1));

        expect(cubit.state, stateAt(20, SeekPreviewFrame.unavailable));
        expect(requested(), [at(10)]);

        cubit
          ..hide()
          ..show(at(20));
        async.elapse(debounce);

        expect(engine.opened, [source, source]);
        expect(requested(), [at(10), at(20)]);
      });
    });
  }

  test('TC247: 10 s without any progress leave only the time although the '
      'position keeps changing', () {
    fakeAsync((async) {
      cubit
        ..setSource(source)
        ..show(at(1));
      async.elapse(debounce + const Duration(seconds: 6));
      answer(async, at(1));

      for (var second = 2; second <= 4; second++) {
        cubit.show(at(second));
        async.elapse(const Duration(seconds: 3));

        expect(cubit.state, stateAt(second, SeekPreviewFrame.loading));
      }
      cubit.show(at(5));
      async.elapse(debounce + const Duration(seconds: 1));

      expect(cubit.state, stateAt(5, SeekPreviewFrame.unavailable));
      expect(engine.releaseCalls, 1);
    });
  });

  test('TC252: a slow scrub over a source that keeps loading does not fail '
      'it', () {
    fakeAsync((async) {
      cubit.setSource(source);
      for (var second = 1; second <= 12; second++) {
        cubit.show(at(second));
        async.elapse(const Duration(seconds: 3));
        engine.reportProgress();

        expect(cubit.state, stateAt(second, SeekPreviewFrame.loading));
      }

      expect(engine.releaseCalls, 0);
    });
  });

  test('TC253: a source that keeps loading without a frame for one position '
      'leaves only the time after 30 s', () {
    fakeAsync((async) {
      cubit
        ..setSource(source)
        ..show(at(10));
      async.elapse(debounce);
      for (var i = 0; i < 5; i++) {
        async.elapse(const Duration(seconds: 5));
        engine.reportProgress();
      }
      async.elapse(const Duration(milliseconds: 4999));

      expect(cubit.state, stateAt(10, SeekPreviewFrame.loading));

      async.elapse(const Duration(milliseconds: 1));

      expect(cubit.state, stateAt(10, SeekPreviewFrame.unavailable));
      expect(engine.releaseCalls, 1);
    });
  });

  test('TC254: progress of a released source starts no count', () {
    fakeAsync((async) {
      cubit
        ..setSource(source)
        ..show(at(10));
      async.elapse(debounce);
      cubit.setSource(other);
      engine.reportProgress();
      async.elapse(const Duration(minutes: 1));

      expect(engine.releaseCalls, 1);
      expect(cubit.state, hidden);
    });
  });

  test('TC255: a hover after leaving the bar gets the full 10 s', () {
    fakeAsync((async) {
      cubit
        ..setSource(source)
        ..show(at(10));
      async.elapse(debounce);
      cubit.hide();
      async.elapse(const Duration(seconds: 9));
      cubit.show(at(20));
      async.elapse(debounce + const Duration(milliseconds: 9999));

      expect(cubit.state, stateAt(20, SeekPreviewFrame.loading));
      expect(engine.releaseCalls, 0);

      async.elapse(const Duration(milliseconds: 1));

      expect(cubit.state, stateAt(20, SeekPreviewFrame.unavailable));
    });
  });

  test('TC248: a source that failed between hovers is reopened by the next '
      'hover, a second failure leaves only the time', () {
    fakeAsync((async) {
      cubit.setSource(source);
      showReady(async, 10);
      cubit
        ..hide()
        ..show(at(20));
      async.elapse(debounce);
      answer(async, null);

      expect(cubit.state, stateAt(20, SeekPreviewFrame.loading));
      expect(engine.releaseCalls, 1);
      expect(engine.opened, [source, source]);
      expect(requested(), [at(10), at(20), at(20)]);

      answer(async, null);
      cubit.show(at(30));
      async.elapse(const Duration(seconds: 1));

      expect(cubit.state, stateAt(30, SeekPreviewFrame.unavailable));
      expect(engine.opened, hasLength(2));
      expect(requested(), hasLength(3));
    });
  });

  test('TC248: failures that arrive while the position changes reopen the '
      'source only once per hover', () {
    fakeAsync((async) {
      cubit
        ..setSource(source)
        ..show(at(1));
      async.elapse(debounce);
      cubit.show(at(2));
      answer(async, null);
      async.elapse(debounce);
      answer(async, null);

      expect(engine.opened, hasLength(2));

      cubit.show(at(3));
      answer(async, null);
      async.elapse(debounce);
      answer(async, null);

      expect(engine.opened, hasLength(2));
      expect(cubit.state, stateAt(3, SeekPreviewFrame.unavailable));
    });
  });

  test('TC228: an unsupported engine gives only the time', () {
    fakeAsync((async) {
      engine.isSupported = false;
      cubit
        ..setSource(source)
        ..show(at(10));
      async.elapse(const Duration(seconds: 1));

      expect(cubit.state, stateAt(10, SeekPreviewFrame.unavailable));
      expect(engine.opened, isEmpty);
    });
  });

  test('TC229: hide cancels a waiting request and ignores a late frame', () {
    fakeAsync((async) {
      cubit
        ..setSource(source)
        ..show(at(10));
      async.elapse(const Duration(milliseconds: 119));
      cubit.hide();
      async.elapse(const Duration(seconds: 1));

      expect(cubit.state, hidden);
      expect(engine.opened, isEmpty);

      cubit.show(at(10));
      async.elapse(debounce);
      cubit.hide();
      answer(async, at(10));

      expect(cubit.state, hidden);
    });
  });

  test('TC230: the same second after hide is ready without a new request', () {
    fakeAsync((async) {
      cubit.setSource(source);
      showReady(async, 10);
      cubit
        ..hide()
        ..show(at(10));
      async.elapse(const Duration(seconds: 1));

      expect(cubit.state, stateAt(10, SeekPreviewFrame.ready));
      expect(requested(), [at(10)]);
    });
  });

  test('TC231: another source drops the old one and its frame', () {
    fakeAsync((async) {
      cubit.setSource(source);
      showReady(async, 10);
      cubit.setSource(other);

      expect(engine.releaseCalls, 1);
      expect(cubit.state, hidden);

      cubit.show(at(10));

      expect(cubit.state, stateAt(10, SeekPreviewFrame.loading));

      async.elapse(debounce);

      expect(engine.opened, [source, other]);
    });
  });

  test('TC231: returning to a second after passing the shown one requests '
      'it', () {
    fakeAsync((async) {
      cubit.setSource(source);
      showReady(async, 10);
      cubit
        ..show(at(20))
        ..show(at(10))
        ..show(at(20));
      async.elapse(debounce);

      expect(requested(), [at(10), at(20)]);
    });
  });

  test('TC231: close disposes the engine once', () async {
    await cubit.close();

    expect(engine.disposeCalls, 1);
  });
}
