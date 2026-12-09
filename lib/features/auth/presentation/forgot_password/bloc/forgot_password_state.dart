import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:equatable/equatable.dart';

class ForgotPasswordState extends Equatable {
  const ForgotPasswordState({
    this.status = AuthFormStatus.idle,
    this.failure,
    this.email,
  });

  final AuthFormStatus status;
  final AuthFailure? failure;
  final String? email;

  @override
  List<Object?> get props => [status, failure, email];
}
