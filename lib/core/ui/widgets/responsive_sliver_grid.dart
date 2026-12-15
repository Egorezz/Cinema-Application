import 'dart:math' as math;

import 'package:cinema_app/core/ui/widgets/content_container.dart';
import 'package:cinema_app/core/ui/widgets/responsive_grid.dart';
import 'package:flutter/widgets.dart';

class ResponsiveSliverGrid extends StatelessWidget {
  const ResponsiveSliverGrid({
    required this._itemCount,
    required this._itemBuilder,
    super.key,
  });

  final int _itemCount;
  final IndexedWidgetBuilder _itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final inset = ContentContainer.horizontalInsetsFor(context, width);
        final contentWidth = math.max(0, width - inset * 2).toDouble();
        return SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          sliver: SliverGrid.builder(
            itemCount: _itemCount,
            itemBuilder: _itemBuilder,
            gridDelegate: ResponsiveGrid.delegateFor(context, contentWidth),
          ),
        );
      },
    );
  }
}
