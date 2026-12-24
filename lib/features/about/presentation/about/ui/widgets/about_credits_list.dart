import 'package:cinema_app/core/l10n/about_strings.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

class AboutCreditsList extends StatelessWidget {
  const AboutCreditsList({super.key});

  static const List<({String role, List<String> names})> credits = [
    (
      role: AboutStrings.starringRole,
      names: [AboutStrings.movies, AboutStrings.series],
    ),
    (role: AboutStrings.rewindRole, names: [AboutStrings.rewindButton]),
    (role: AboutStrings.stuntRole, names: [AboutStrings.fullscreenButton]),
    (role: AboutStrings.memoryRole, names: [AboutStrings.continueWatching]),
    (role: AboutStrings.editingRole, names: [AboutStrings.nextEpisode]),
    (role: AboutStrings.oneMoreRole, names: [AboutStrings.episodeList]),
    (role: AboutStrings.cateringRole, names: [AboutStrings.popcorn]),
    (role: AboutStrings.viewerRole, names: [AboutStrings.viewer]),
    (role: AboutStrings.noHarmRole, names: [AboutStrings.whileRewinding]),
    (role: AboutStrings.postCreditsRole, names: [AboutStrings.creditsAgain]),
  ];

  static const double _entryGap = 72;
  static const double _roleGap = 6;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isMobile = context.screenSize == ScreenSize.mobile;
    final roleStyle = (isMobile ? textTheme.titleMedium : textTheme.titleLarge)
        ?.copyWith(fontWeight: FontWeight.w400, color: AppColors.onHeaderMuted);
    final nameStyle = isMobile
        ? textTheme.headlineLarge
        : textTheme.displayMedium;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _entryGap,
        children: [
          for (final credit in credits)
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  credit.role,
                  style: roleStyle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: _roleGap),
                for (final name in credit.names)
                  Text(
                    name,
                    style: nameStyle?.copyWith(
                      color: name == AboutStrings.viewer
                          ? AppColors.onHeaderAccent
                          : AppColors.onHeader,
                    ),
                    textAlign: TextAlign.center,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
