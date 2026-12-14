import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/widgets/home_carousel.dart';
import 'package:material_ui/material_ui.dart';

class HomeCarouselSkeleton extends StatelessWidget {
  const HomeCarouselSkeleton({super.key, this._title});

  static const int _itemCount = 8;
  static const double _titleBarWidth = 160;
  static const double _titleBarHeight = 22;

  final String? _title;

  @override
  Widget build(BuildContext context) {
    final itemWidth = HomeCarousel.itemWidthOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_title case final title?)
          Text(title, style: Theme.of(context).textTheme.titleLarge)
        else
          const Skeleton(width: _titleBarWidth, height: _titleBarHeight),
        const SizedBox(height: AppSpacing.s),
        SizedBox(
          height: HomeCarousel.listHeightOf(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _itemCount,
            separatorBuilder: (context, index) =>
                const SizedBox(width: HomeCarousel.itemSpacing),
            itemBuilder: (context, index) =>
                SizedBox(width: itemWidth, child: const PosterCardSkeleton()),
          ),
        ),
      ],
    );
  }
}
