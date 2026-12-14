import 'package:cinema_app/features/catalog/domain/failures/catalog_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class CatalogFailureMapper {
  const CatalogFailureMapper();

  CatalogFailure fromRequestError(Object error) => switch (error) {
    sb.PostgrestException() => const CatalogUnknownFailure(),
    _ => const CatalogNetworkFailure(),
  };
}
