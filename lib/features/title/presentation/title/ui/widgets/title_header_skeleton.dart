import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_poster.dart';
import 'package:flutter/widgets.dart';

class TitleHeaderSkeleton extends StatelessWidget {
  const TitleHeaderSkeleton({super.key});

  static const double _lineBarHeight = 16;
  static const double _shortBarWidthFactor = 0.4;

  static double _heroHeightOf(ScreenSize size) => switch (size) {
    ScreenSize.mobile => 360,
    ScreenSize.tablet => 360,
    ScreenSize.desktop => 460,
  };

  @override
  Widget build(BuildContext context) {
    final heroHeight = _heroHeightOf(context.screenSize);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: heroHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const Skeleton(borderRadius: 0),
              Center(
                child: ContentContainer(
                  child: Align(
                    alignment: context.screenSize == ScreenSize.mobile
                        ? Alignment.center
                        : Alignment.centerLeft,
                    child: SizedBox(
                      height: heroHeight - 2 * AppSpacing.xl,
                      child: const AspectRatio(
                        aspectRatio: TitlePoster.aspectRatio,
                        child: Skeleton(borderRadius: AppSpacing.radiusM),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: AppSpacing.l),
          child: ContentContainer(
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
        ),
      ],
    );
  }
}
