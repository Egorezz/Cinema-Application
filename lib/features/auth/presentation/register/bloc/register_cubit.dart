import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_up.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit({required this._signUp}) : super(const RegisterState());

  final SignUp _signUp;

  Future<void> submit({required String email, required String password}) async {
    if (state.status == AuthFormStatus.submitting) return;
    emit(const RegisterState(status: AuthFormStatus.submitting));
    try {
      final result = await _signUp(email: email, password: password);
      if (isClosed) return;
      emit(
        RegisterState(
          status: AuthFormStatus.success,
          outcome: result.outcome,
          email: result.email,
        ),
      );
    } on AuthFailure catch (failure) {
      if (isClosed) return;
      emit(RegisterState(status: AuthFormStatus.failure, failure: failure));
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) return;
      emit(
        const RegisterState(
          status: AuthFormStatus.failure,
          failure: UnknownAuthFailure(),
        ),
      );
    }
  }

  void clearFailure() {
    if (state.status != AuthFormStatus.failure) return;
    emit(const RegisterState());
  }
}
