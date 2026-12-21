import 'package:cinema_app/features/title/domain/entities/link_share_outcome.dart';

abstract interface class LinkShareService {
  Future<LinkShareOutcome> share({required String title, required String path});
}
