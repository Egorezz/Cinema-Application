import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/features/auth/domain/repositories/admin_access_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/presentation/forgot_password/bloc/forgot_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/login/bloc/login_cubit.dart';
import 'package:cinema_app/features/auth/presentation/register/bloc/register_cubit.dart';
import 'package:cinema_app/features/auth/presentation/reset_password/bloc/reset_password_cubit.dart';
import 'package:cinema_app/features/auth/presentation/shared/bloc/auth/auth_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../helpers/fake_auth_repository.dart';

void main() {
  test('TC15: registerFeatures wires all auth cubits as factories', () async {
    final locator = GetIt.asNewInstance()
      ..registerSingleton<AuthRepository>(FakeAuthRepository())
      ..registerSingleton<AdminAccessRepository>(FakeAdminAccessRepository());
    AppDependencies(locator)
        .registerFeatures(launchUri: Uri.parse('http://localhost:3000/'));

    final cubits = [
      locator<AuthCubit>(),
      locator<LoginCubit>(),
      locator<RegisterCubit>(),
      locator<ForgotPasswordCubit>(),
      locator<ResetPasswordCubit>(),
    ];
    final first = locator<LoginCubit>();
    final second = locator<LoginCubit>();

    expect(identical(first, second), isFalse);

    for (final cubit in [...cubits, first, second]) {
      await cubit.close();
    }
  });
}
