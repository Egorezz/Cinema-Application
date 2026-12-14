import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/presentation/shared/ui/auth_failure_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC152: every AuthFailure maps to its AuthStrings text', () {
    const cases = <(AuthFailure, String)>[
      (InvalidCredentialsFailure(), AuthStrings.invalidCredentials),
      (EmailNotConfirmedFailure(), AuthStrings.emailNotConfirmed),
      (UserAlreadyExistsFailure(), AuthStrings.userAlreadyExists),
      (WeakPasswordFailure(), AuthStrings.weakPassword),
      (SamePasswordFailure(), AuthStrings.samePassword),
      (RateLimitedFailure(), AuthStrings.rateLimited),
      (AuthNetworkFailure(), AuthStrings.network),
      (UnknownAuthFailure(), AuthStrings.unknown),
    ];

    for (final (failure, text) in cases) {
      expect(failure.message, text, reason: '${failure.runtimeType}');
    }
  });
}
