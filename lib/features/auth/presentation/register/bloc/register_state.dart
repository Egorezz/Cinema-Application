import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:equatable/equatable.dart';

class RegisterState extends Equatable {
  const RegisterState({
    this.status = AuthFormStatus.idle,
    this.failure,
    this.outcome,
    this.email,
  });

  final AuthFormStatus status;
  final AuthFailure? failure;
  final SignUpOutcome? outcome;
  final String? email;

  @override
  List<Object?> get props => [status, failure, outcome, email];
}
