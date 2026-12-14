import 'package:cinema_app/core/l10n/catalog_strings.dart';
import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';

extension CatalogFailureMessage on CatalogFailure {
  String get rowMessage => switch (this) {
    CatalogNetworkFailure() => CatalogStrings.rowOffline,
    CatalogUnknownFailure() => CatalogStrings.rowError,
  };
}
