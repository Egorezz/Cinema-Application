import 'dart:js_interop';

import 'package:web/web.dart';

@JS('Hls')
extension type Hls._(JSObject _) implements JSObject {
  external Hls([HlsConfig config]);

  external static bool isSupported();

  @JS('Events')
  external static HlsEvents get events;

  external int loadLevel;

  external void startLoad(num startPosition);

  external void loadSource(String url);

  external void attachMedia(HTMLMediaElement media);

  external void on(String event, JSFunction listener);

  external void destroy();
}

extension type HlsConfig._(JSObject _) implements JSObject {
  external factory HlsConfig({
    bool autoStartLoad,
    int maxBufferLength,
    int maxMaxBufferLength,
    int maxBufferSize,
    int backBufferLength,
  });
}

extension type HlsEvents._(JSObject _) implements JSObject {
  @JS('ERROR')
  external String get error;

  @JS('MANIFEST_PARSED')
  external String get manifestParsed;
}

extension type HlsErrorData._(JSObject _) implements JSObject {
  external bool? get fatal;

  external String? get type;

  external String? get details;
}
