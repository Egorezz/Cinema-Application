import 'package:cinema_app/features/title/domain/entities/link_share_outcome.dart';
import 'package:cinema_app/features/title/domain/services/link_share_service.dart';

class FakeLinkShareService implements LinkShareService {
  FakeLinkShareService({this.outcome = LinkShareOutcome.copied});

  LinkShareOutcome outcome;
  Future<void>? gate;
  Error? error;
  final List<({String title, String path})> calls = [];

  @override
  Future<LinkShareOutcome> share({
    required String title,
    required String path,
  }) async {
    calls.add((title: title, path: path));
    final pending = gate;
    if (pending != null) await pending;
    final thrown = error;
    if (thrown != null) throw thrown;
    return outcome;
  }
}
