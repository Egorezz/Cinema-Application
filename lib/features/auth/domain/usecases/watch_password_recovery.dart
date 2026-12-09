import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:cinema_app/features/auth/domain/repositories/auth_repository.dart';

class WatchPasswordRecovery {
  const WatchPasswordRecovery({
    required this._repository,
    required this._launchUri,
  });

  final AuthRepository _repository;
  final Uri _launchUri;

  bool get _openedFromRecoveryLink =>
      _launchUri.path == AppRoutes.resetPassword &&
      _launchUri.queryParameters.containsKey('code');

  Stream<AuthUser> call() {
    if (!_openedFromRecoveryLink) return const Stream.empty();
    return _repository.passwordRecoveryRequests();
  }
}
