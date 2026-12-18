import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_backdrop.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_hero.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_poster.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_sheet_edge.dart';
import 'package:flutter/widgets.dart';

class TitleHeaderSkeleton extends StatelessWidget {
  const TitleHeaderSkeleton({super.key});

  static const double _lineBarHeight = 16;
  static const double _titleBarHeight = 28;
  static const double _titleBarWidth = 220;
  static const double _metaBarWidth = 140;
  static const double _shortBarWidthFactor = 0.4;

  @override
  Widget build(BuildContext context) {
    final size = context.screenSize;
    final isMobile = size == ScreenSize.mobile;
    final poster = SizedBox(
      key: const Key('title_poster_skeleton'),
      width: TitlePoster.widthOf(size),
      child: const AspectRatio(
        aspectRatio: TitlePoster.aspectRatio,
        child: Skeleton(borderRadius: AppSpacing.radiusM),
      ),
    );
    const titleBars = [
      Skeleton(width: _titleBarWidth, height: _titleBarHeight),
      SizedBox(height: AppSpacing.s),
      Skeleton(width: _metaBarWidth, height: _lineBarHeight),
    ];
    final content = isMobile
        ? Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.l,
              bottom: AppSpacing.l + TitleSheetEdge.height,
            ),
            child: ContentContainer(
              child: Column(
                children: [
                  poster,
                  const SizedBox(height: AppSpacing.m),
                  ...titleBars,
                ],
              ),
            ),
          )
        : ConstrainedBox(
            constraints: BoxConstraints(minHeight: TitleHero.minHeightOf(size)),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.xl,
                  bottom: AppSpacing.xl + TitleSheetEdge.height,
                ),
                child: ContentContainer(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      poster,
                      const SizedBox(width: AppSpacing.xl),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: titleBars,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned.fill(child: TitleBackdrop.fallback),
            content,
            const Positioned(
              left: 0,
              right: 0,
              bottom: -TitleSheetEdge.seamOverlap,
              child: TitleSheetEdge(),
            ),
          ],
        ),
        const ContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: _shortBarWidthFactor,
                child: Skeleton(height: _lineBarHeight),
              ),
              SizedBox(height: AppSpacing.m),
              Skeleton(height: _lineBarHeight),
              SizedBox(height: AppSpacing.s),
              Skeleton(height: _lineBarHeight),
            ],
          ),
        ),
      ],
    );
  }
}
