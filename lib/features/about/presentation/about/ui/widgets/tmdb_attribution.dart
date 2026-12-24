import 'package:cinema_app/core/l10n/about_strings.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

class TmdbAttribution extends StatelessWidget {
  const TmdbAttribution({super.key});

  static const logoAsset = 'assets/images/tmdb_logo.png';
  static const double _logoHeight = 16;
  static const double _noticeSize = 13;
  static const double _runGap = 10;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.l,
        vertical: AppSpacing.m,
      ),
      decoration: const BoxDecoration(
        color: AppColors.header,
        border: Border(top: BorderSide(color: AppColors.headerMenuBorder)),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.l,
        runSpacing: _runGap,
        children: [
          Image.asset(
            logoAsset,
            height: _logoHeight,
            fit: BoxFit.contain,
            color: AppColors.onHeader,
            semanticLabel: AboutStrings.tmdbName,
          ),
          Text(
            AboutStrings.tmdbNotice,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: _noticeSize,
              color: AppColors.onHeaderAccent,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
