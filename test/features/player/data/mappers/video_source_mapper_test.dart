import 'package:cinema_app/features/player/data/mappers/video_source_mapper.dart';
import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC3: rows with an unknown format, an http url or an unparsable url '
      'are skipped', () {
    final sources = const VideoSourceMapper().sources(<dynamic>[
      <String, dynamic>{
        'id': 1,
        'url': 'https://cdn.example.com/a.mpd',
        'format': 'dash',
      },
      <String, dynamic>{
        'id': 2,
        'url': 'http://cdn.example.com/b.m3u8',
        'format': 'hls',
      },
      <String, dynamic>{'id': 3, 'url': 'https://[::1', 'format': 'mp4'},
      <String, dynamic>{
        'id': 4,
        'url': 'https://cdn.example.com/d.mp4',
        'format': 'mp4',
      },
    ]);

    expect(sources, [
      VideoSource(
        id: 4,
        url: Uri.parse('https://cdn.example.com/d.mp4'),
        format: VideoFormat.mp4,
      ),
    ]);
  });
}
