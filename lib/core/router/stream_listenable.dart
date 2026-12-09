import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';

class StreamListenable extends ChangeNotifier {
  StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners(), onError: _onError);
  }

  late final StreamSubscription<Object?> _subscription;

  void _onError(Object error, StackTrace stackTrace) => log(
    'refresh stream error skipped',
    name: 'router',
    error: error,
    stackTrace: stackTrace,
  );

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
