import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/features/auth/domain/entities/user_role.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/user_role_repository.dart';
import 'package:get_it/get_it.dart';

import 'fake_auth_repository.dart';

class FakeAppLocator {
  const FakeAppLocator({
    this._authRepository,
    this._roleRepository,
    this._isAdmin = false,
    this._launchUri,
  });

  final AuthRepository? _authRepository;
  final UserRoleRepository? _roleRepository;
  final bool _isAdmin;
  final Uri? _launchUri;

  Future<GetIt> create() async {
    final locator = GetIt.asNewInstance()
      ..registerSingleton<AuthRepository>(
        _authRepository ?? FakeAuthRepository(),
      )
      ..registerSingleton<UserRoleRepository>(
        _roleRepository ??
            FakeUserRoleRepository(
              role: _isAdmin ? UserRole.admin : UserRole.user,
            ),
      );
    final dependencies = AppDependencies(locator)
      ..registerFeatures(
        launchUri: _launchUri ?? Uri.parse('http://localhost:3000/'),
      );
    await dependencies.start();
    return locator;
  }
}
