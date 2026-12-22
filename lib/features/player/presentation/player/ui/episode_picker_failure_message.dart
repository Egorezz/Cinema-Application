import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/features/title/domain/failures/title_failure.dart';

extension EpisodePickerFailureMessage on TitleFailure {
  String get message => switch (this) {
    TitleNetworkFailure() => AppStrings.offlineMessage,
    TitleUnknownFailure() => AppStrings.errorMessage,
  };
}
