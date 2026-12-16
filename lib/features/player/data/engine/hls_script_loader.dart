import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart';

class HlsScriptLoader {
  const HlsScriptLoader();

  static const _scriptPath = 'vendor/hls/hls.min.js';
  static const _hlsGlobal = 'Hls';
  static const _amdDefineGlobal = 'define';

  static Future<void>? _pending;

  Future<void> ensureLoaded() {
    if (globalContext.has(_hlsGlobal)) return Future.value();
    return _pending ??= _inject().whenComplete(() => _pending = null);
  }

  Future<void> _inject() async {
    final script = HTMLScriptElement()
      ..src = Uri.parse(document.baseURI).resolve(_scriptPath).toString();
    final loaded = EventStreamProviders.loadEvent.forTarget(script).first;
    final failed = EventStreamProviders.errorEvent.forTarget(script).first;
    final amdDefine = globalContext[_amdDefineGlobal];
    if (amdDefine != null) globalContext[_amdDefineGlobal] = null;
    try {
      document.head?.append(script);
      final result = await Future.any([
        loaded.then((_) => true),
        failed.then((_) => false),
      ]);
      if (!result || !globalContext.has(_hlsGlobal)) {
        script.remove();
        throw StateError('hls.js script failed to load');
      }
    } finally {
      if (amdDefine != null) globalContext[_amdDefineGlobal] = amdDefine;
    }
  }
}
