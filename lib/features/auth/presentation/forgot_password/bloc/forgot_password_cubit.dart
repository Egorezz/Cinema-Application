import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  ForgotPasswordCubit(this._repository) : super(const ForgotPasswordState());

  final AuthRepository _repository;

  Future<void> submit({required String email, String? returnTo}) async {
    if (state.status == AuthFormStatus.submitting) return;
    emit(const ForgotPasswordState(status: AuthFormStatus.submitting));
    try {
      await _repository.sendPasswordReset(
        email: email.trim(),
        returnTo: returnTo,
      );
      if (isClosed) return;
      emit(const ForgotPasswordState(status: AuthFormStatus.success));
    } on AuthFailure catch (failure) {
      if (isClosed) return;
      emit(
        ForgotPasswordState(status: AuthFormStatus.failure, failure: failure),
      );
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) return;
      emit(
        const ForgotPasswordState(
          status: AuthFormStatus.failure,
          failure: UnknownAuthFailure(),
        ),
      );
    }
  }

  void clearFailure() {
    if (state.status != AuthFormStatus.failure) return;
    emit(const ForgotPasswordState());
  }
}
