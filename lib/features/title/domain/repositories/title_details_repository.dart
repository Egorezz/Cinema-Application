import 'package:cinema_app/features/title/domain/entities/title_details.dart';

abstract interface class TitleDetailsRepository {
  Future<TitleDetails?> getById(int id);
}
