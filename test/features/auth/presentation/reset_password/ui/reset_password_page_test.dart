import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cinema_app/app/app.dart';
import 'package:cinema_app/core/l10n/auth_strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/failures/auth_failure.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_state.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/ui/reset_password_page.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_state.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/recovery_exit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/fake_app_locator.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

class _MockAuthCubit extends MockCubit<AuthState> implements AuthCubit;

class _MockResetPasswordCubit extends MockCubit<ResetPasswordState>
    implements ResetPasswordCubit;

void main() {
  const user = AuthUser(id: 'u1', email: 'user@cinema.local');
  const newField = Key('reset_password_new');
  const confirmField = Key('reset_password_confirm');
  const submit = Key('reset_password_submit');
  const formError = Key('auth_form_error');

  late _MockAuthRepository repository;
  late StreamController<AuthUser> recoveries;
  late StreamController<AuthUser?> changes;

  setUp(() {
    repository = _MockAuthRepository();
    recoveries = StreamController<AuthUser>.broadcast();
    changes = StreamController<AuthUser?>.broadcast();
    when(() => repository.currentUser).thenReturn(user);
    when(() => repository.authStateChanges()).thenAnswer((_) => changes.stream);
    when(() => repository.passwordRecoveryRequests())
        .thenAnswer((_) => recoveries.stream);
    when(() => repository.signOutEverywhere()).thenAnswer((_) async {});
  });

  tearDown(() async {
    await recoveries.close();
    await changes.close();
  });

  void stubUpdate(Future<void> Function() answer) {
    when(() => repository.updatePassword(password: any(named: 'password')))
        .thenAnswer((_) => answer());
  }

  Future<void> pumpPage(
    WidgetTester tester, {
    bool recovering = true,
    String location = AppRoutes.resetPassword,
  }) async {
    tester.view
      ..physicalSize = const Size(800, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CinemaApp(
        locator: await FakeAppLocator(
          authRepository: repository,
          launchUri: Uri.parse('http://localhost:3000/reset-password?code=x'),
        ).create(),
        initialLocation: location,
      ),
    );
    await tester.pumpAndSettle();
    if (!recovering) return;
    recoveries.add(user);
    await tester.pumpAndSettle();
  }

  Future<void> fillAndSubmit(
    WidgetTester tester, {
    String password = 'newpass1',
    String? confirm,
  }) async {
    await tester.enterText(find.byKey(newField), password);
    await tester.enterText(find.byKey(confirmField), confirm ?? password);
    await tester.tap(find.byKey(submit));
    await tester.pumpAndSettle();
  }

  Finder inField(Key field, String text) =>
      find.descendant(of: find.byKey(field), matching: find.text(text));

  group('TC49: reset password page', () {
    testWidgets('signed in without a recovery event shows the invalid-link '
        'view that leads to forgot-password', (tester) async {
      await pumpPage(tester, recovering: false);

      expect(find.byKey(const Key('reset_password_invalid')), findsOneWidget);
      expect(find.byKey(newField), findsNothing);

      await tester.tap(find.text(AuthStrings.requestNewLink));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('forgot_password_page')), findsOneWidget);
    });

    testWidgets('mismatched confirmation never updates the password', (
      tester,
    ) async {
      await pumpPage(tester);

      await fillAndSubmit(tester, confirm: 'other123');

      expect(inField(confirmField, AuthStrings.passwordsDoNotMatch), findsOne);
      verifyNever(
        () => repository.updatePassword(password: any(named: 'password')),
      );
    });

    testWidgets('same password is shown under the new-password field', (
      tester,
    ) async {
      stubUpdate(() async => throw const SamePasswordFailure());
      await pumpPage(tester);

      await fillAndSubmit(tester);

      expect(inField(newField, AuthStrings.samePassword), findsOne);
      expect(find.byKey(formError), findsNothing);
    });

    testWidgets('network failure is shown above the button', (tester) async {
      stubUpdate(() async => throw const AuthNetworkFailure());
      await pumpPage(tester);

      await fillAndSubmit(tester);

      expect(
        tester.widget<Text>(find.byKey(formError)).data,
        AuthStrings.network,
      );
    });

    testWidgets('matching passwords save, sign out and lead to login', (
      tester,
    ) async {
      stubUpdate(() async {
        when(() => repository.currentUser).thenReturn(null);
        changes.add(null);
      });
      await pumpPage(tester);

      await fillAndSubmit(tester);

      verify(() => repository.updatePassword(password: 'newpass1')).called(1);
      final done = find.byKey(const Key('reset_password_done'));
      expect(done, findsOneWidget);
      expect(find.text(AuthStrings.passwordChangedSignIn), findsOneWidget);
      final authState = tester.element(done).read<AuthCubit>().state;
      expect(authState.user, isNull);
      expect(authState.recoveringPassword, isFalse);

      await tester.tap(find.byKey(const Key('reset_password_to_login')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login_page')), findsOneWidget);
    });
  });

  testWidgets('TC119: cancel signs out of the recovery session and opens '
      'home', (tester) async {
    when(() => repository.signOut()).thenAnswer((_) async {
      when(() => repository.currentUser).thenReturn(null);
      changes.add(null);
    });
    await pumpPage(tester);

    await tester.tap(find.byKey(const Key('reset_password_cancel')));
    await tester.pumpAndSettle();

    verify(() => repository.signOut()).called(1);
    expect(find.byKey(const Key('home_page')), findsOneWidget);
  });

  testWidgets('TC60: sign-out while saving keeps the form instead of the '
      'invalid-link view', (tester) async {
    final pending = Completer<void>();
    stubUpdate(() {
      when(() => repository.currentUser).thenReturn(null);
      changes.add(null);
      return pending.future;
    });
    await pumpPage(tester);

    await tester.enterText(find.byKey(newField), 'newpass1');
    await tester.enterText(find.byKey(confirmField), 'newpass1');
    await tester.tap(find.byKey(submit));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('reset_password_invalid')), findsNothing);
    expect(find.byKey(newField), findsOneWidget);

    pending.complete();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reset_password_done')), findsOneWidget);
  });

  group('TC65: the return path survives the reset page', () {
    const location = '/reset-password?from=%2Fwatch%2F1';

    String? fromOf(WidgetTester tester, Key page) =>
        GoRouter.of(tester.element(find.byKey(page)))
            .state
            .uri
            .queryParameters['from'];

    testWidgets('success leads to login with it', (tester) async {
      stubUpdate(() async {
        when(() => repository.currentUser).thenReturn(null);
        changes.add(null);
      });
      await pumpPage(tester, location: location);
      await fillAndSubmit(tester);

      await tester.tap(find.byKey(const Key('reset_password_to_login')));
      await tester.pumpAndSettle();

      expect(fromOf(tester, const Key('login_page')), '/watch/1');
    });

    testWidgets('an invalid link leads to forgot-password with it', (
      tester,
    ) async {
      await pumpPage(tester, recovering: false, location: location);

      await tester.tap(find.text(AuthStrings.requestNewLink));
      await tester.pumpAndSettle();

      expect(fromOf(tester, const Key('forgot_password_page')), '/watch/1');
    });
  });

  testWidgets('TC61: a new submit attempt clears the previous server error', (
    tester,
  ) async {
    stubUpdate(() async => throw const SamePasswordFailure());
    await pumpPage(tester);
    await fillAndSubmit(tester);
    expect(inField(newField, AuthStrings.samePassword), findsOne);

    await fillAndSubmit(tester, password: 'another1', confirm: 'mismatch');

    expect(inField(newField, AuthStrings.samePassword), findsNothing);
    expect(inField(confirmField, AuthStrings.passwordsDoNotMatch), findsOne);
  });

  group('TC140: a recovery exit leaves the reset page', () {
    const recoveringState = AuthState.authenticated(
      user,
      recoveringPassword: true,
    );
    const homeStub = Key('home_stub');

    Future<(_MockAuthCubit, GoRouter)> pumpWithExit(
      WidgetTester tester,
      RecoveryExit exit,
    ) async {
      final auth = _MockAuthCubit();
      final reset = _MockResetPasswordCubit();
      whenListen(
        auth,
        Stream.value(recoveringState.copyWith(recoveryExit: exit)),
        initialState: recoveringState,
      );
      when(() => reset.state).thenReturn(const ResetPasswordState());
      final router = GoRouter(
        initialLocation: AppRoutes.resetPassword,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const Scaffold(key: homeStub),
          ),
          GoRoute(
            path: AppRoutes.resetPassword,
            builder: (_, _) => BlocProvider<ResetPasswordCubit>.value(
              value: reset,
              child: const ResetPasswordPage(),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        BlocProvider<AuthCubit>.value(
          value: auth,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return (auth, router);
    }

    testWidgets('(a) moved away -> home with the SnackBar', (tester) async {
      final (auth, router) = await pumpWithExit(tester, RecoveryExit.movedAway);

      expect(find.text(AuthStrings.recoveryMovedAway), findsOneWidget);
      expect(router.state.uri.path, AppRoutes.home);
      expect(find.byKey(homeStub), findsOneWidget);
      verify(auth.acknowledgeRecoveryExit).called(1);
    });

    testWidgets('(b) cancelled -> home without a SnackBar', (tester) async {
      final (auth, router) = await pumpWithExit(tester, RecoveryExit.cancelled);

      expect(router.state.uri.path, AppRoutes.home);
      expect(find.byType(SnackBar), findsNothing);
      verify(auth.acknowledgeRecoveryExit).called(1);
    });
  });

  testWidgets('TC149: an exit already set when the page opens is handled', (
    tester,
  ) async {
    final auth = _MockAuthCubit();
    final reset = _MockResetPasswordCubit();
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: const AuthState.authenticated(
        user,
        recoveringPassword: true,
      ).copyWith(recoveryExit: RecoveryExit.movedAway),
    );
    when(() => reset.state).thenReturn(const ResetPasswordState());
    final router = GoRouter(
      initialLocation: AppRoutes.resetPassword,
      routes: [
        GoRoute(path: AppRoutes.home, builder: (_, _) => const Scaffold()),
        GoRoute(
          path: AppRoutes.resetPassword,
          builder: (_, _) => BlocProvider<ResetPasswordCubit>.value(
            value: reset,
            child: const ResetPasswordPage(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider<AuthCubit>.value(
        value: auth,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AuthStrings.recoveryMovedAway), findsOneWidget);
    expect(router.state.uri.path, AppRoutes.home);
    verify(auth.acknowledgeRecoveryExit).called(1);
  });
}
