import 'package:cinema_app/app/route_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  var adminCalls = 0;

  setUp(() => adminCalls = 0);

  Future<bool> Function() adminAnswer(Future<bool> Function() answer) => () {
    adminCalls++;
    return answer();
  };

  Future<String?> guard(
    String location, {
    required bool isSignedIn,
    Future<bool> Function()? isAdmin,
  }) => guardRedirect(
    location: Uri.parse(location),
    isSignedIn: isSignedIn,
    isAdmin: isAdmin ?? adminAnswer(() async => false),
  );

  test('TC1: guest on an auth-only route goes to login with from', () async {
    for (final location in const [
      '/watch/1',
      '/watch/1?t=30',
      '/watch/movie/5',
      '/subscriptions',
      '/profile',
      '/admin',
      '/admin/titles',
    ]) {
      final redirect = await guard(location, isSignedIn: false);

      final uri = Uri.parse(redirect ?? '');
      expect(uri.path, '/login', reason: location);
      expect(uri.queryParameters['from'], location, reason: location);
    }
  });

  test(
    'TC2: signed-in user passes auth-only routes without admin check',
    () async {
      for (final location in const ['/watch/1', '/subscriptions', '/profile']) {
        expect(
          await guard(location, isSignedIn: true),
          isNull,
          reason: location,
        );
      }
      expect(adminCalls, 0);
    },
  );

  test('TC3: non-admin or failed admin check on /admin goes home', () async {
    for (final location in const ['/admin', '/admin/titles']) {
      expect(await guard(location, isSignedIn: true), '/', reason: location);
      expect(
        await guard(
          location,
          isSignedIn: true,
          isAdmin: adminAnswer(() async => throw Exception('rpc failed')),
        ),
        '/',
        reason: location,
      );
    }
  });

  test('TC4: admin opens /admin', () async {
    expect(
      await guard(
        '/admin',
        isSignedIn: true,
        isAdmin: adminAnswer(() async => true),
      ),
      isNull,
    );
  });

  test('TC5: guest passes public routes without admin check', () async {
    for (final location in const ['/', '/about', '/login', '/register']) {
      expect(
        await guard(location, isSignedIn: false),
        isNull,
        reason: location,
      );
    }
    expect(adminCalls, 0);
  });

  test('TC6: signed-in user on login/register goes to the safe from', () async {
    expect(
      await guard('/login?from=%2Fwatch%2F1', isSignedIn: true),
      '/watch/1',
    );
    expect(await guard('/register', isSignedIn: true), '/');
    expect(await guard('/login?from=https://evil.com', isSignedIn: true), '/');
  });

  test('TC51: password recovery routes', () async {
    for (final location in const ['/forgot-password', '/reset-password']) {
      for (final isSignedIn in const [true, false]) {
        expect(
          await guard(location, isSignedIn: isSignedIn),
          isNull,
          reason: '$location signedIn=$isSignedIn',
        );
      }
    }
  });
}
