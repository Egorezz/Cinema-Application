import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/features/auth/presentation/validators/auth_validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC1: email is required, must look like an email, is trimmed', () {
    expect(AuthValidators.email(''), AuthStrings.emailRequired);
    expect(AuthValidators.email('a@b'), AuthStrings.emailInvalid);
    expect(AuthValidators.email('a b@c.d'), AuthStrings.emailInvalid);
    expect(AuthValidators.email(' user@cinema.local '), isNull);
  });

  test('TC2: new password needs 6 chars, login password only non-empty', () {
    expect(AuthValidators.newPassword('12345'), AuthStrings.passwordTooShort);
    expect(AuthValidators.newPassword('123456'), isNull);
    expect(AuthValidators.loginPassword(''), AuthStrings.passwordRequired);
    expect(AuthValidators.loginPassword('1'), isNull);
  });

  test('TC3: confirmation must match the password', () {
    final validate = AuthValidators.confirmPassword(() => 'abcdef');

    expect(validate('abcdeg'), AuthStrings.passwordsDoNotMatch);
    expect(validate('abcdef'), isNull);
  });

  test('TC35: empty confirmation is required, even with an empty password', () {
    expect(
      AuthValidators.confirmPassword(() => '')(''),
      AuthStrings.confirmPasswordRequired,
    );
    expect(
      AuthValidators.confirmPassword(() => 'abcdef')(''),
      AuthStrings.confirmPasswordRequired,
    );
  });
}
