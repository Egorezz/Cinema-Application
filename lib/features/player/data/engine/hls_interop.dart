import 'dart:js_interop';

import 'package:web/web.dart';

@JS('Hls')
extension type Hls._(JSObject _) implements JSObject {
  external Hls([HlsConfig config]);

  external static bool isSupported();

  @JS('Events')
  external static HlsEvents get events;

  external int loadLevel;

  external JSArray<HlsLevel> get levels;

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

  @JS('FRAG_BUFFERED')
  external String get fragBuffered;
}

extension type HlsLevel._(JSObject _) implements JSObject {
  external HlsLevelDetails? get details;
}

extension type HlsLevelDetails._(JSObject _) implements JSObject {
  external JSArray<HlsFragment> get fragments;
}

extension type HlsFragment._(JSObject _) implements JSObject {
  external double get start;

  external double get duration;
}

extension type HlsErrorData._(JSObject _) implements JSObject {
  external bool? get fatal;

  external String? get type;

  external String? get details;
}
