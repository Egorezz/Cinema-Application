import 'package:cinema_app/features/catalog/domain/entities/title_type.dart';
import 'package:cinema_app/features/title/domain/entities/watch_target.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:cinema_app/features/title/domain/usecases/get_watch_target.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/watch_button_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef WatchButtonCubitFactory = WatchButtonCubit Function(
  int titleId,
  TitleType type,
);

class WatchButtonCubit extends Cubit<WatchButtonState> {
  WatchButtonCubit({
    required this._titleId,
    required this._type,
    required this._getWatchTarget,
  }) : super(const WatchButtonState());

  final int _titleId;
  final TitleType _type;
  final GetWatchTarget _getWatchTarget;

  Future<void> load() async {
    if (state.status != WatchButtonStatus.loading) {
      emit(const WatchButtonState());
    }
    final WatchTarget? target;
    try {
      target = await _getWatchTarget(titleId: _titleId, type: _type);
    } on TitleFailure {
      if (isClosed) return;
      emit(const WatchButtonState(status: WatchButtonStatus.failure));
      return;
    }
    if (isClosed) return;
    emit(WatchButtonState(status: WatchButtonStatus.success, target: target));
  }
}
