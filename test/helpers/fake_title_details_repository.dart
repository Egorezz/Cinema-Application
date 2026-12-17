import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/repositories/title_details_repository.dart';

class FakeTitleDetailsRepository implements TitleDetailsRepository {
  FakeTitleDetailsRepository({this.result});

  TitleDetails? result;
  TitleFailure? failure;
  final List<int> calls = [];

  @override
  Future<TitleDetails?> getById(int id) async {
    calls.add(id);
    final error = failure;
    if (error != null) throw error;
    return result;
  }
}
