import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/repositories/home_repository.dart';

class GetPopularTitles {
  const GetPopularTitles({required this._repository});

  final HomeRepository _repository;

  Future<List<HomeTitle>> call({int? genreId}) =>
      _repository.popularTitles(genreId: genreId);
}
