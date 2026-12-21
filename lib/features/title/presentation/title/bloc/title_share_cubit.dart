import 'dart:developer';

import 'package:cinema_app/features/title/domain/entities/link_share_outcome.dart';
import 'package:cinema_app/features/title/domain/usecases/share_link.dart';
import 'package:cinema_app/features/title/presentation/title/bloc/title_share_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TitleShareCubit extends Cubit<TitleShareState> {
  TitleShareCubit({required this._shareLink}) : super(const TitleShareState());

  final ShareLink _shareLink;

  Future<void> share({required String title, required String path}) async {
    if (state.status == TitleShareStatus.sharing) return;
    emit(const TitleShareState(status: TitleShareStatus.sharing));
    LinkShareOutcome outcome;
    try {
      outcome = await _shareLink(title: title, path: path);
    } on Object catch (error, stackTrace) {
      log('share failed', name: 'share', error: error, stackTrace: stackTrace);
      outcome = LinkShareOutcome.failed;
    }
    if (isClosed) return;
    emit(
      TitleShareState(
        status: switch (outcome) {
          LinkShareOutcome.shared => TitleShareStatus.shared,
          LinkShareOutcome.copied => TitleShareStatus.copied,
          LinkShareOutcome.cancelled => TitleShareStatus.cancelled,
          LinkShareOutcome.failed => TitleShareStatus.failed,
        },
      ),
    );
  }
}
