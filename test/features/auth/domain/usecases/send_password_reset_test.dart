import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/send_password_reset.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  test('TC3: sends the trimmed email with the return path and returns '
      'it', () async {
    final repository = _MockAuthRepository();
    when(
      () => repository.sendPasswordReset(
        email: any(named: 'email'),
        returnTo: any(named: 'returnTo'),
      ),
    ).thenAnswer((_) async {});

    final sentTo = await SendPasswordReset(repository: repository)(
      email: ' a@b.c ',
      returnTo: '/watch/1',
    );

    expect(sentTo, 'a@b.c');
    verify(
      () => repository.sendPasswordReset(email: 'a@b.c', returnTo: '/watch/1'),
    ).called(1);
  });
}
