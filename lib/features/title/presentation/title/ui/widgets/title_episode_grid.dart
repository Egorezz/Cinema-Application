import 'dart:math' as math;

import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:cinema_app/core/ui/widgets/widgets.dart';
import 'package:cinema_app/features/title/presentation/title/ui/widgets/title_episode_card.dart';
import 'package:flutter/widgets.dart';

class TitleEpisodeGrid extends StatelessWidget {
  const TitleEpisodeGrid({
    required this._itemCount,
    required this._itemBuilder,
    super.key,
  });

  static const double _spacing = AppSpacing.m;

  final int _itemCount;
  final IndexedWidgetBuilder _itemBuilder;

  static int _columnsOf(ScreenSize size) => switch (size) {
    ScreenSize.mobile => 1,
    ScreenSize.tablet => 2,
    ScreenSize.desktop => 3,
  };

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final inset = ContentContainer.horizontalInsetsFor(context, width);
        final contentWidth = math.max(0, width - inset * 2).toDouble();
        final columns = _columnsOf(context.screenSize);
        final cellWidth = math.max(
          0,
          (contentWidth - _spacing * (columns - 1)) / columns,
        );
        return SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          sliver: SliverGrid.builder(
            itemCount: _itemCount,
            itemBuilder: _itemBuilder,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: _spacing,
              crossAxisSpacing: _spacing,
              mainAxisExtent:
                  cellWidth / TitleEpisodeCard.imageAspectRatio +
                  TitleEpisodeCard.textBlockHeightOf(context),
            ),
          ),
        );
      },
    );
  }
}
