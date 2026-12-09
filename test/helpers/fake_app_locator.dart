import 'package:cinema_app/app/di.dart';
import 'package:cinema_app/features/auth/domain/repositories/admin_access_repository.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:get_it/get_it.dart';

import 'fake_auth_repository.dart';

class FakeAppLocator {
  const FakeAppLocator({
    this._authRepository,
    this._isAdmin = false,
    this._launchUri,
  });

  final AuthRepository? _authRepository;
  final bool _isAdmin;
  final Uri? _launchUri;

  GetIt create() {
    final locator = GetIt.asNewInstance()
      ..registerSingleton<AuthRepository>(
        _authRepository ?? FakeAuthRepository(),
      )
      ..registerSingleton<AdminAccessRepository>(
        FakeAdminAccessRepository(isAdmin: _isAdmin),
      );
    AppDependencies(locator).registerFeatures(
      launchUri: _launchUri ?? Uri.parse('http://localhost:3000/'),
    );
    return locator;
  }
}
