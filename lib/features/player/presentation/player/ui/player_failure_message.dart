import 'package:cinema_app/core/l10n/player_strings.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/features/player/domain/failures/player_failure.dart';

extension PlayerFailureMessage on PlayerFailure {
  String get message => switch (this) {
    PlayerNetworkFailure() => AppStrings.offlineMessage,
    PlayerPlaybackFailure() => PlayerStrings.playbackError,
    PlayerUnknownFailure() => AppStrings.errorMessage,
  };
}
