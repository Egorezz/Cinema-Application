import 'package:cinema_app/features/title/domain/failures/title_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class TitleFailureMapper {
  const TitleFailureMapper();

  TitleFailure fromRequestError(Object error) => switch (error) {
    sb.PostgrestException() ||
    Error() ||
    FormatException() => const TitleUnknownFailure(),
    _ => const TitleNetworkFailure(),
  };
}
