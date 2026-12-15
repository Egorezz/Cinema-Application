import 'package:cinema_app/core/errors/failure.dart';
import 'package:cinema_app/core/errors/network_failure.dart';

sealed class PlayerFailure extends Failure {
  const PlayerFailure();
}

final class PlayerNetworkFailure extends PlayerFailure
    implements NetworkFailure {
  const PlayerNetworkFailure();
}

final class PlayerUnknownFailure extends PlayerFailure {
  const PlayerUnknownFailure();
}

final class PlayerPlaybackFailure extends PlayerFailure {
  const PlayerPlaybackFailure();
}
