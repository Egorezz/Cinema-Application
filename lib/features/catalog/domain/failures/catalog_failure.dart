import 'package:cinema_app/core/errors/failure.dart';
import 'package:cinema_app/core/errors/network_failure.dart';

sealed class CatalogFailure extends Failure {
  const CatalogFailure();
}

final class CatalogNetworkFailure extends CatalogFailure
    implements NetworkFailure {
  const CatalogNetworkFailure();
}

final class CatalogUnknownFailure extends CatalogFailure {
  const CatalogUnknownFailure();
}
