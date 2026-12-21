import 'dart:developer';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:cinema_app/features/title/domain/entities/link_share_outcome.dart';
import 'package:cinema_app/features/title/domain/services/link_share_service.dart';
import 'package:web/web.dart';

class PlatformLinkShareServiceImpl implements LinkShareService {
  PlatformLinkShareServiceImpl();

  static const _coarsePointerQuery = '(pointer: coarse)';
  static const _abortError = 'AbortError';

  @override
  Future<LinkShareOutcome> share({
    required String title,
    required String path,
  }) async {
    final url = '${window.location.origin}$path';
    if (_canShareNatively) {
      try {
        await window.navigator.share(ShareData(title: title, url: url)).toDart;
        return LinkShareOutcome.shared;
      } on Object catch (error) {
        if (_domExceptionName(error) == _abortError) {
          return LinkShareOutcome.cancelled;
        }
        log('native share failed: $error', name: 'share');
      }
    }
    return await _copy(url);
  }

  bool get _canShareNatively =>
      window.navigator.has('share') &&
      window.matchMedia(_coarsePointerQuery).matches;

  Future<LinkShareOutcome> _copy(String url) async {
    if (!window.navigator.has('clipboard')) {
      log('clipboard is not available', name: 'share');
      return LinkShareOutcome.failed;
    }
    try {
      await window.navigator.clipboard.writeText(url).toDart;
      return LinkShareOutcome.copied;
    } on Object catch (error) {
      log('copy link failed: $error', name: 'share');
      return LinkShareOutcome.failed;
    }
  }

  String? _domExceptionName(Object error) {
    final value = error.jsify();
    if (value == null || !value.isA<DOMException>()) return null;
    return (value as DOMException).name;
  }
}
