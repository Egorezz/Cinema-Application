import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/auth/data/repositories/supabase_admin_access_repository_impl.dart';
import 'package:cinema_app/features/auth/data/repositories/supabase_auth_repository_impl.dart';
import 'package:cinema_app/features/auth/domain/repositories/admin_access_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/usecases/get_current_user.dart';
import 'package:cinema_app/features/auth/domain/usecases/send_password_reset.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_in.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_out.dart';
import 'package:cinema_app/features/auth/domain/usecases/sign_up.dart';
import 'package:cinema_app/features/auth/domain/usecases/update_password.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_auth_user.dart';
import 'package:cinema_app/features/auth/domain/usecases/watch_password_recovery.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_cubit.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_cubit.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:get_it/get_it.dart';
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
      ..registerSingleton<AdminAccessRepository>(
        SupabaseAdminAccessRepositoryImpl(client),
      );
  }

  void registerFeatures({required Uri launchUri}) {
    _registerAuthUseCases(launchUri);
    _registerAuthCubits();
  }

  void _registerAuthUseCases(Uri launchUri) {
    _locator
      ..registerLazySingleton(
        () => GetCurrentUser(repository: _locator<AuthRepository>()),
      )
      ..registerLazySingleton(
        () => WatchAuthUser(repository: _locator<AuthRepository>()),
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

  void _registerAuthCubits() {
    _locator
      ..registerFactory(
        () => AuthCubit(
          getCurrentUser: _locator<GetCurrentUser>(),
          watchAuthUser: _locator<WatchAuthUser>(),
          watchPasswordRecovery: _locator<WatchPasswordRecovery>(),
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
