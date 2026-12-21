import 'package:cinema_app/features/title/domain/entities/link_share_outcome.dart';
import 'package:cinema_app/features/title/domain/services/link_share_service.dart';

class PlatformLinkShareServiceImpl implements LinkShareService {
  PlatformLinkShareServiceImpl();

  @override
  Future<LinkShareOutcome> share({
    required String title,
    required String path,
  }) async => LinkShareOutcome.failed;
}
