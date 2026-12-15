import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';

abstract interface class TitlesRepository {
  Future<List<HomeTitle>> page({
    required int offset,
    required int limit,
    TitleType? type,
  });
}
