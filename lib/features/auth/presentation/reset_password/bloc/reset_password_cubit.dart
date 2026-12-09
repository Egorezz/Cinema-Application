import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/usecases/update_password.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ResetPasswordCubit extends Cubit<ResetPasswordState> {
  ResetPasswordCubit({required this._updatePassword})
    : super(const ResetPasswordState());

  final UpdatePassword _updatePassword;

  Future<void> submit({required String password}) async {
    if (state.status == AuthFormStatus.submitting) return;
    emit(const ResetPasswordState(status: AuthFormStatus.submitting));
    try {
      await _updatePassword(password: password);
      if (isClosed) return;
      emit(const ResetPasswordState(status: AuthFormStatus.success));
    } on AuthFailure catch (failure) {
      if (isClosed) return;
      emit(
        ResetPasswordState(status: AuthFormStatus.failure, failure: failure),
      );
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) return;
      emit(
        const ResetPasswordState(
          status: AuthFormStatus.failure,
          failure: UnknownAuthFailure(),
        ),
      );
    }
  }

  void clearFailure() {
    if (state.status != AuthFormStatus.failure) return;
    emit(const ResetPasswordState());
  }
}
