import 'package:cinema_app/core/l10n/subscription_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

class SeriesEndedLabel extends StatelessWidget {
  const SeriesEndedLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      SubscriptionStrings.seriesEnded,
      key: const Key('series_ended_label'),
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(color: AppColors.onHeaderMuted),
    );
  }
}
