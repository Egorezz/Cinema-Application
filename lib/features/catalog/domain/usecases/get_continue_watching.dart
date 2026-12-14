import 'package:cinema_app/features/catalog/domain/entities/continue_watching_item.dart';
import 'package:cinema_app/features/catalog/domain/repositories/home_repository.dart';

class GetContinueWatching {
  const GetContinueWatching({required this._repository});

  final HomeRepository _repository;

  Future<List<ContinueWatchingItem>> call() => _repository.continueWatching();
}
