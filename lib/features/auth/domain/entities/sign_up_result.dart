import 'package:cinema_app/features/auth/domain/entities/sign_up_outcome.dart';
import 'package:equatable/equatable.dart';

class SignUpResult extends Equatable {
  const SignUpResult({required this.outcome, required this.email});

  final SignUpOutcome outcome;
  final String email;

  @override
  List<Object?> get props => [outcome, email];
}
