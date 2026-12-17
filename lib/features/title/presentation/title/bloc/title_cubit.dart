import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/usecases/get_title_details.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TitleCubit extends Cubit<TitleState> {
  TitleCubit({required this._titleId, required this._getTitleDetails})
    : super(const TitleState());

  final int _titleId;
  final GetTitleDetails _getTitleDetails;

  Future<void> load() async {
    if (state.status != TitleStatus.loading) emit(const TitleState());
    final TitleDetails? details;
    try {
      details = await _getTitleDetails(_titleId);
    } on TitleFailure catch (failure) {
      if (isClosed) return;
      emit(TitleState(status: TitleStatus.failure, failure: failure));
      return;
    }
    if (isClosed) return;
    emit(
      details == null
          ? const TitleState(status: TitleStatus.notFound)
          : TitleState(status: TitleStatus.success, details: details),
    );
  }

  Future<void> retry() => load();
}
