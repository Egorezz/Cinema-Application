import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';

abstract interface class WatchTargetRepository {
  Future<WatchTarget?> getWatchTarget({
    required int titleId,
    required TitleType type,
  });
}
