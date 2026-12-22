import 'package:cinema_app/features/player/data/mappers/watch_progress_mapper.dart';
import 'package:cinema_app/features/player/domain/entities/watch_progress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mapper = WatchProgressMapper();

  test('TC1: a progress row maps to WatchProgress, wrong types throw '
      'FormatException', () {
    expect(
      mapper.progress({
        'position_sec': 120,
        'duration_sec': 600,
        'is_finished': false,
      }),
      const WatchProgress(
        position: Duration(minutes: 2),
        duration: Duration(minutes: 10),
        isFinished: false,
      ),
    );
    expect(
      () => mapper.progress({
        'position_sec': '120',
        'duration_sec': 600,
        'is_finished': null,
      }),
      throwsFormatException,
    );
  });
}
