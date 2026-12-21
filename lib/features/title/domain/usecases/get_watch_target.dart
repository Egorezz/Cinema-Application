import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';
import 'package:cinema_app/features/title/domain/repositories/watch_target_repository.dart';

class GetWatchTarget {
  const GetWatchTarget({required this._repository});

  final WatchTargetRepository _repository;

  Future<WatchTarget?> call({required int titleId, required TitleType type}) =>
      _repository.getWatchTarget(titleId: titleId, type: type);
}
