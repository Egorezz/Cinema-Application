import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/utils/clock.dart';
import 'package:cinema_app/features/auth/data/repositories/session_repository_impl.dart';
import 'package:cinema_app/features/auth/data/repositories/shared_preferences_recovery_marker_repository_impl.dart';
import 'package:cinema_app/features/auth/data/repositories/supabase_auth_repository_impl.dart';
import 'package:cinema_app/features/auth/data/repositories/supabase_user_role_repository_impl.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/recovery_marker_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/session_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/user_role_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/finish_password_recovery.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_session.dart';
import 'package:cinema_app/features/auth/domain/usecases/resolve_user_access.dart';
import 'package:cinema_app/features/auth/domain/usecases/send_password_reset.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_in.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_out.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_up.dart';
import 'package:cinema_app/features/auth/domain/usecases/update_password.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_password_recovery.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_session.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_cubit.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_cubit.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

class AppDependencies {
  const AppDependencies(this._locator);

  final GetIt _locator;

  void registerBackend(SupabaseClient client) {
    _locator
      ..registerSingleton<AuthRepository>(
        SupabaseAuthRepositoryImpl(
          client.auth,
          passwordResetRedirectUrl: Uri.base
              .resolve(AppRoutes.resetPassword)
              .toString(),
        ),
      )
      ..registerSingleton<UserRoleRepository>(
        SupabaseUserRoleRepositoryImpl(client),
      )
      ..registerSingleton<RecoveryMarkerRepository>(
        SharedPreferencesRecoveryMarkerRepositoryImpl(SharedPreferencesAsync()),
      )
      ..registerSingleton<Clock>(const Clock());
  }

  void registerFeatures({required Uri launchUri}) {
    _registerAuthUseCases(launchUri);
    _registerSession();
    _registerAuthCubits();
  }

  Future<void> start() => _locator<SessionRepository>().restore();

  void _registerAuthUseCases(Uri launchUri) {
    _locator
      ..registerLazySingleton(
        () => ResolveUserAccess(repository: _locator<UserRoleRepository>()),
      )
      ..registerLazySingleton(
        () => WatchPasswordRecovery(
          repository: _locator<AuthRepository>(),
          launchUri: launchUri,
        ),
      )
      ..registerLazySingleton(
        () => SignIn(repository: _locator<AuthRepository>()),
      )
      ..registerLazySingleton(
        () => SignUp(repository: _locator<AuthRepository>()),
      )
      ..registerLazySingleton(
        () => SignOut(repository: _locator<AuthRepository>()),
      )
      ..registerLazySingleton(
        () => SendPasswordReset(repository: _locator<AuthRepository>()),
      )
      ..registerLazySingleton(
        () => UpdatePassword(repository: _locator<AuthRepository>()),
      );
  }

  void _registerSession() {
    final session = SessionRepositoryImpl(
      authRepository: _locator<AuthRepository>(),
      resolveUserAccess: _locator<ResolveUserAccess>(),
      watchPasswordRecovery: _locator<WatchPasswordRecovery>(),
      recoveryMarker: _locator<RecoveryMarkerRepository>(),
      clock: _locator<Clock>(),
    );
    _locator
      ..registerSingleton<SessionRepository>(
        session,
        dispose: (_) => session.dispose(),
      )
      ..registerLazySingleton(
        () => GetCurrentSession(repository: _locator<SessionRepository>()),
      )
      ..registerLazySingleton(
        () => WatchSession(repository: _locator<SessionRepository>()),
      )
      ..registerLazySingleton(
        () => FinishPasswordRecovery(repository: _locator<SessionRepository>()),
      );
  }

  void _registerAuthCubits() {
    _locator
      ..registerFactory(
        () => AuthCubit(
          getCurrentSession: _locator<GetCurrentSession>(),
          watchSession: _locator<WatchSession>(),
          finishPasswordRecovery: _locator<FinishPasswordRecovery>(),
          signOut: _locator<SignOut>(),
        ),
      )
      ..registerFactory(() => LoginCubit(signIn: _locator<SignIn>()))
      ..registerFactory(() => RegisterCubit(signUp: _locator<SignUp>()))
      ..registerFactory(
        () => ForgotPasswordCubit(
          sendPasswordReset: _locator<SendPasswordReset>(),
        ),
      )
      ..registerFactory(
        () => ResetPasswordCubit(updatePassword: _locator<UpdatePassword>()),
      );
  }
}
