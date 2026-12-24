import 'package:cinema_app/core/l10n/about_strings.dart';
import 'package:cinema_app/core/l10n/strings.dart';
import 'package:cinema_app/core/router/app_routes.dart';
import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/about/presentation/about/ui/widgets/about_poster_wall.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AboutHero extends StatelessWidget {
  const AboutHero({super.key});

  static const double _heightFraction = 0.82;
  static const double _minHeight = 520;
  static const double _maxHeight = 760;
  static const double _seamOverlap = 2;
  static const double _contentBottomPadding = 60;
  static const double _brandSize = 84;
  static const double _brandSizeMobile = 48;
  static const double _brandLetterSpacing = 8;
  static const double _brandLineHeight = 1.1;
  static const double _taglineSize = 19;
  static const double _taglineMaxWidth = 480;
  static const double _taglineTopGap = 18;
  static const double _taglineBottomGap = 28;
  static const double _glowWidth = 1120;
  static const double _glowHeight = 600;
  static const double _glowCenterFraction = 0.45;
  static const double _glowAlpha = 0.82;
  static const List<double> _scrimAlphas = [0.30, 0.45, 0.90, 1];
  static const List<double> _scrimStops = [0, 0.50, 0.84, 1];

  @override
  Widget build(BuildContext context) {
    final height = (MediaQuery.sizeOf(context).height * _heightFraction)
        .clamp(_minHeight, _maxHeight)
        .floorToDouble();
    final textTheme = Theme.of(context).textTheme;
    final isMobile = context.screenSize == ScreenSize.mobile;

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(
            bottom: _seamOverlap,
            child: RepaintBoundary(child: AboutPosterWall()),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    for (final alpha in _scrimAlphas)
                      AppColors.header.withValues(alpha: alpha),
                  ],
                  stops: _scrimStops,
                ),
              ),
            ),
          ),
          Positioned(
            top: height * _glowCenterFraction - _glowHeight / 2,
            left: 0,
            right: 0,
            height: _glowHeight,
            child: OverflowBox(
              minWidth: _glowWidth,
              maxWidth: _glowWidth,
              child: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox.square(
                  dimension: _glowHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          AppColors.header.withValues(alpha: _glowAlpha),
                          AppColors.header.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.l,
              0,
              AppSpacing.l,
              _contentBottomPadding,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.only(left: _brandLetterSpacing),
                    child: Text(
                      AppStrings.brandName,
                      style: textTheme.displayLarge?.copyWith(
                        fontSize: isMobile ? _brandSizeMobile : _brandSize,
                        height: _brandLineHeight,
                        fontWeight: FontWeight.w800,
                        letterSpacing: _brandLetterSpacing,
                        color: AppColors.onHeader,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: _taglineTopGap),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _taglineMaxWidth),
                  child: Text(
                    AboutStrings.tagline,
                    style: textTheme.bodyLarge?.copyWith(
                      fontSize: _taglineSize,
                      color: AppColors.onHeader,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: _taglineBottomGap),
                AppButton.primary(
                  label: AboutStrings.openCatalog,
                  onPressed: () => context.go(AppRoutes.titlesLocation()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
