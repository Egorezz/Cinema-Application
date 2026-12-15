import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/domain/repositories/titles_repository.dart';

class GetTitlesPage {
  const GetTitlesPage({required this._repository});

  final TitlesRepository _repository;

  Future<List<HomeTitle>> call({
    required int offset,
    required int limit,
    TitleType? type,
  }) => _repository.page(offset: offset, limit: limit, type: type);
}
