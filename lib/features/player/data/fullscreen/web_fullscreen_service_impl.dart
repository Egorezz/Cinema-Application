import 'dart:async';
import 'dart:developer';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:cinema_app/features/player/data/platform/apple_touch_device.dart';
import 'package:cinema_app/features/player/domain/services/fullscreen_service.dart';
import 'package:web/web.dart';

class PlatformFullscreenServiceImpl implements FullscreenService {
  PlatformFullscreenServiceImpl() {
    document.addEventListener(_changeEvent, _changeListener);
  }

  static const _changeEvent = 'fullscreenchange';
  static const _landscape = 'landscape';
  static const _coarsePointerQuery = '(pointer: coarse)';

  final _changes = StreamController<bool>.broadcast();
  late final JSFunction _changeListener = ((Event _) => _onChange()).toJS;
  bool _disposed = false;

  @override
  bool get isSupported =>
      !AppleTouchDevice.isDetected && document.fullscreenEnabled;

  @override
  bool get isFullscreen => document.fullscreenElement != null;

  @override
  Stream<bool> get changes => _changes.stream;

  @override
  Future<void> enter() async {
    final root = document.documentElement;
    if (root == null) return;
    try {
      await root.requestFullscreen().toDart;
    } on Object catch (error) {
      log('fullscreen was not entered: $error', name: 'player');
      return;
    }
    await _lockLandscape();
  }

  @override
  Future<void> exit() async {
    if (!isFullscreen) return;
    try {
      await document.exitFullscreen().toDart;
    } on Object catch (error) {
      log('fullscreen was not exited: $error', name: 'player');
    }
    _unlockOrientation();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    document.removeEventListener(_changeEvent, _changeListener);
    await _changes.close();
  }

  Future<void> _lockLandscape() async {
    if (!window.matchMedia(_coarsePointerQuery).matches) return;
    if (!window.screen.has('orientation')) return;
    try {
      await window.screen.orientation.lock(_landscape).toDart;
    } on Object catch (error) {
      log('orientation was not locked: $error', name: 'player');
    }
  }

  void _unlockOrientation() {
    if (!window.screen.has('orientation')) return;
    try {
      window.screen.orientation.unlock();
    } on Object catch (error) {
      log('orientation was not unlocked: $error', name: 'player');
    }
  }

  void _onChange() {
    if (_disposed) return;
    final fullscreen = isFullscreen;
    if (!fullscreen) _unlockOrientation();
    _changes.add(fullscreen);
  }
}
