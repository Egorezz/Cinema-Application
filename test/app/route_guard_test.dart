import 'package:cinema_app/app/route_guard.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/entities/user_access.dart';
import 'package:cinema_app/features/auth/domain/entities/user_session.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetCurrentSession extends Mock implements GetCurrentSession;

void main() {
  const user = AuthUser(id: 'u1', email: 'user@cinema.local');
  const signedIn = UserSession.signedIn(user, access: UserAccess.none());
  const signedInAdmin = UserSession.signedIn(
    user,
    access: UserAccess(canOpenAdmin: true),
  );
  const recovering = UserSession.signedIn(
    user,
    access: UserAccess.none(),
    recoveringPassword: true,
  );

  late _MockGetCurrentSession getCurrentSession;
  late RouteGuard guard;

  setUp(() {
    getCurrentSession = _MockGetCurrentSession();
    guard = RouteGuard(getCurrentSession);
  });

  void sessionIs(UserSession session) =>
      when(() => getCurrentSession()).thenReturn(session);

  void expectLoginWithReturn(String? redirect, String location) {
    final uri = Uri.parse(redirect ?? '');
    expect(uri.path, '/login', reason: location);
    expect(uri.queryParameters['from'], location, reason: location);
  }

  test('TC94: holdRecovery keeps a recovering user on /reset-password', () {
    sessionIs(recovering);
    for (final location in const ['/profile', '/', '/watch/1']) {
      expect(
        guard.holdRecovery(Uri.parse(location)),
        '/reset-password',
        reason: location,
      );
    }
    expect(guard.holdRecovery(Uri.parse('/reset-password')), isNull);

    sessionIs(signedIn);
    expect(guard.holdRecovery(Uri.parse('/profile')), isNull);
  });

  test('TC78: requireSignIn sends a guest to login with the return param', () {
    const locations = [
      '/watch/1',
      '/watch/1?t=30',
      '/watch/movie/5',
      '/subscriptions',
      '/profile',
    ];
    sessionIs(const UserSession.guest());
    for (final location in locations) {
      expectLoginWithReturn(guard.requireSignIn(Uri.parse(location)), location);
    }

    sessionIs(signedIn);
    for (final location in locations) {
      expect(guard.requireSignIn(Uri.parse(location)), isNull);
    }
  });

  test('TC79: requireAdmin reads access from the session without a role '
      'fetch', () {
    sessionIs(const UserSession.guest());
    expectLoginWithReturn(guard.requireAdmin(Uri.parse('/admin')), '/admin');

    sessionIs(signedIn);
    expect(guard.requireAdmin(Uri.parse('/admin')), '/');

    sessionIs(signedInAdmin);
    expect(guard.requireAdmin(Uri.parse('/admin')), isNull);
    verify(() => getCurrentSession()).called(3);
  });

  test(
    'TC80: leaveAuthPage sends a signed-in user to the safe return path',
    () {
      sessionIs(signedIn);
      expect(
        guard.leaveAuthPage(Uri.parse('/login?from=%2Fwatch%2F1')),
        '/watch/1',
      );
      expect(guard.leaveAuthPage(Uri.parse('/register')), '/');
      expect(
        guard.leaveAuthPage(Uri.parse('/login?from=https://evil.com')),
        '/',
      );

      sessionIs(const UserSession.guest());
      expect(guard.leaveAuthPage(Uri.parse('/login')), isNull);
    },
  );
}
