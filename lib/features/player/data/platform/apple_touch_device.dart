import 'package:web/web.dart';

abstract final class AppleTouchDevice {
  static final _appleMobileAgent = RegExp('iPhone|iPad|iPod');

  static bool get isDetected {
    final userAgent = window.navigator.userAgent;
    if (_appleMobileAgent.hasMatch(userAgent)) return true;
    return userAgent.contains('Macintosh') &&
        window.navigator.maxTouchPoints > 1;
  }
}
