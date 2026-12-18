import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_episode_card.dart';
import 'package:flutter/widgets.dart';

class TitleEpisodeCardSkeleton extends StatelessWidget {
  const TitleEpisodeCardSkeleton({super.key});

  static const double _titleBarHeight = 14;
  static const double _metaBarHeight = 12;
  static const double _metaWidthFactor = 0.4;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AspectRatio(
          aspectRatio: TitleEpisodeCard.imageAspectRatio,
          child: Skeleton(borderRadius: AppSpacing.radiusM),
        ),
        SizedBox(
          height: TitleEpisodeCard.textBlockHeightOf(context),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: AppSpacing.s),
              Skeleton(height: _titleBarHeight),
              SizedBox(height: AppSpacing.xs),
              FractionallySizedBox(
                widthFactor: _metaWidthFactor,
                child: Skeleton(height: _metaBarHeight),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
