import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_form_status.dart';
import 'package:equatable/equatable.dart';

class LoginState extends Equatable {
  const LoginState({this.status = AuthFormStatus.idle, this.failure});

  final AuthFormStatus status;
  final AuthFailure? failure;

  @override
  List<Object?> get props => [status, failure];
}
