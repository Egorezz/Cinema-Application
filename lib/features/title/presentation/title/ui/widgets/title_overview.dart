import 'package:cinema_app/core/l10n/title_strings.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';

class TitleOverview extends StatelessWidget {
  const TitleOverview({required this._overview, super.key});

  static const double _maxTextWidth = 760;

  final String _overview;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ContentContainer(
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxTextWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(TitleStrings.overviewHeading, style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.s),
              Text(_overview, style: textTheme.bodyLarge),
            ],
          ),
        ),
      ),
    );
  }
}
