import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/domain/repositories/title_details_repository.dart';

class GetTitleDetails {
  const GetTitleDetails({required this._repository});

  final TitleDetailsRepository _repository;

  Future<TitleDetails?> call(int id) => _repository.getById(id);
}
