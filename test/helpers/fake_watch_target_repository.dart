import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/repositories/watch_target_repository.dart';

class FakeWatchTargetRepository implements WatchTargetRepository {
  FakeWatchTargetRepository({this.result});

  WatchTarget? result;
  TitleFailure? failure;
  final List<(int, TitleType)> calls = [];

  @override
  Future<WatchTarget?> getWatchTarget({
    required int titleId,
    required TitleType type,
  }) async {
    calls.add((titleId, type));
    final error = failure;
    if (error != null) throw error;
    return result;
  }
}
