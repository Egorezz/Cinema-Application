import 'package:cinema_app/features/catalog/domain/entities/catalog_genre.dart';
import 'package:cinema_app/features/catalog/domain/repositories/home_repository.dart';

class GetCatalogGenres {
  const GetCatalogGenres({required this._repository});

  final HomeRepository _repository;

  Future<List<CatalogGenre>> call() => _repository.catalogGenres();
}
