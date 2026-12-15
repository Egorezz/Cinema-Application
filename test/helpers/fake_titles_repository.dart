import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:cinema_app/features/catalog/domain/repositories/titles_repository.dart';

class FakeTitlesRepository implements TitlesRepository {
  FakeTitlesRepository({this.titles = const []});

  List<HomeTitle> titles;
  CatalogFailure? failure;
  final List<({int offset, int limit, TitleType? type})> calls = [];

  @override
  Future<List<HomeTitle>> page({
    required int offset,
    required int limit,
    TitleType? type,
  }) async {
    calls.add((offset: offset, limit: limit, type: type));
    final error = failure;
    if (error != null) throw error;
    return titles
        .where((title) => type == null || title.type == type)
        .skip(offset)
        .take(limit)
        .toList();
  }
}
