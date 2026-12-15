import 'package:cinema_app/features/player/domain/failures/player_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class PlayerFailureMapper {
  const PlayerFailureMapper();

  PlayerFailure fromRequestError(Object error) => switch (error) {
    sb.PostgrestException() => const PlayerUnknownFailure(),
    _ => const PlayerNetworkFailure(),
  };
}
