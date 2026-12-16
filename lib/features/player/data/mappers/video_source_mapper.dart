import 'dart:developer';

import 'package:cinema_app/features/player/domain/entities/video_format.dart';
import 'package:cinema_app/features/player/domain/entities/video_source.dart';

class VideoSourceMapper {
  const VideoSourceMapper();

  List<VideoSource> sources(List<dynamic> rows) => [
    for (final row in rows) ?_source(row),
  ];

  VideoSource? _source(Object? row) {
    final source = _tryParse(row);
    if (source == null) {
      log('video source row skipped: $row', name: 'player');
    }
    return source;
  }

  VideoSource? _tryParse(Object? row) {
    if (row is! Map<String, dynamic>) return null;
    final id = row['id'];
    final format = _format(row['format']);
    final url = _url(row['url']);
    if (id is! num || format == null || url == null) return null;
    return VideoSource(id: id.toInt(), url: url, format: format);
  }

  VideoFormat? _format(Object? value) => switch (value) {
    'hls' => VideoFormat.hls,
    'mp4' => VideoFormat.mp4,
    _ => null,
  };

  Uri? _url(Object? value) {
    if (value is! String) return null;
    final url = Uri.tryParse(value);
    if (url == null || url.scheme != 'https' || url.host.isEmpty) return null;
    return url;
  }
}
