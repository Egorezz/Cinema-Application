import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._repository) : super(const LoginState());

  final AuthRepository _repository;

  Future<void> submit({required String email, required String password}) async {
    if (state.status == AuthFormStatus.submitting) return;
    emit(const LoginState(status: AuthFormStatus.submitting));
    try {
      await _repository.signIn(email: email.trim(), password: password);
      if (isClosed) return;
      emit(const LoginState(status: AuthFormStatus.success));
    } on AuthFailure catch (failure) {
      if (isClosed) return;
      emit(LoginState(status: AuthFormStatus.failure, failure: failure));
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) return;
      emit(
        const LoginState(
          status: AuthFormStatus.failure,
          failure: UnknownAuthFailure(),
        ),
      );
    }
  }

  void clearFailure() {
    if (state.status != AuthFormStatus.failure) return;
    emit(const LoginState());
  }
}
