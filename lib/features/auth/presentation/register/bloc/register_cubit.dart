import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit(this._repository) : super(const RegisterState());

  final AuthRepository _repository;

  Future<void> submit({required String email, required String password}) async {
    if (state.status == AuthFormStatus.submitting) return;
    final trimmedEmail = email.trim();
    emit(const RegisterState(status: AuthFormStatus.submitting));
    try {
      final outcome = await _repository.signUp(
        email: trimmedEmail,
        password: password,
      );
      if (isClosed) return;
      emit(
        RegisterState(
          status: AuthFormStatus.success,
          outcome: outcome,
          email: trimmedEmail,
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
