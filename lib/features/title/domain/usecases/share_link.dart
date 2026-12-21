import 'package:cinema_app/features/title/domain/entities/link_share_outcome.dart';
import 'package:cinema_app/features/title/domain/services/link_share_service.dart';

class ShareLink {
  const ShareLink({required this._service});

  final LinkShareService _service;

  Future<LinkShareOutcome> call({
    required String title,
    required String path,
  }) => _service.share(title: title, path: path);
}
