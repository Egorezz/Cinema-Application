import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_colors.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/title/domain/entities/title_details.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_backdrop.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_info.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_poster.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_sheet_edge.dart';
import 'package:flutter/widgets.dart';

class TitleHero extends StatelessWidget {
  const TitleHero({required this._details, super.key, this._action});

  final TitleDetails _details;
  final Widget? _action;

  static double minHeightOf(ScreenSize size) => switch (size) {
    ScreenSize.mobile => 0,
    ScreenSize.tablet => 360,
    ScreenSize.desktop => 460,
  };

  static DecoratedBox _scrim(
    AlignmentGeometry begin,
    AlignmentGeometry end,
    double from,
    double to,
  ) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: begin,
        end: end,
        colors: [
          AppColors.header.withValues(alpha: from),
          AppColors.header.withValues(alpha: to),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final size = context.screenSize;
    final isMobile = size == ScreenSize.mobile;
    final poster = TitlePoster(
      key: const Key('title_poster'),
      path: _details.posterPath,
    );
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
                  TitleInfo(
                    key: const Key('title_info'),
                    details: _details,
                    onDark: true,
                    centered: true,
                  ),
                  if (_action case final action?) ...[
                    const SizedBox(height: AppSpacing.l),
                    action,
                  ],
                ],
              ),
            ),
          )
        : ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeightOf(size)),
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TitleInfo(
                              key: const Key('title_info'),
                              details: _details,
                              onDark: true,
                            ),
                            if (_action case final action?) ...[
                              const SizedBox(height: AppSpacing.l),
                              action,
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
    return Stack(
      key: const Key('title_hero'),
      clipBehavior: Clip.none,
      children: [
        if (_details.backdropPath case final backdrop?)
          Positioned.fill(
            child: TitleBackdrop(
              key: const Key('title_backdrop'),
              path: backdrop,
            ),
          )
        else
          const Positioned.fill(child: TitleBackdrop.fallback),
        if (isMobile)
          Positioned.fill(
            child: _scrim(Alignment.topCenter, Alignment.bottomCenter, 0.4, 1),
          )
        else ...[
          Positioned.fill(
            child: _scrim(
              Alignment.centerLeft,
              Alignment.centerRight,
              0.9,
              0.4,
            ),
          ),
          Positioned.fill(
            child: _scrim(Alignment.topCenter, Alignment.bottomCenter, 0, 1),
          ),
        ],
        content,
        const Positioned(
          left: 0,
          right: 0,
          bottom: -TitleSheetEdge.seamOverlap,
          child: TitleSheetEdge(key: Key('title_sheet_edge')),
        ),
      ],
    );
  }
}
