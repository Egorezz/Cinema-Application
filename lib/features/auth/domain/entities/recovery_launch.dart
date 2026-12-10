import 'package:cinema_app/core/router/app_routes.dart';
import 'package:equatable/equatable.dart';

class RecoveryLaunch extends Equatable {
  const RecoveryLaunch(this.uri);

  final Uri uri;

  bool get isRecoveryLink =>
      uri.path == AppRoutes.resetPassword &&
      uri.queryParameters.containsKey('code');

  @override
  List<Object?> get props => [uri];
}
