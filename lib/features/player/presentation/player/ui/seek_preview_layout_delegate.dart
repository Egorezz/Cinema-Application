import 'dart:math';

import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:flutter/widgets.dart';

class SeekPreviewLayoutDelegate extends SingleChildLayoutDelegate {
  const SeekPreviewLayoutDelegate({
    required this._anchor,
    required this._safePadding,
  });

  final Offset _anchor;
  final EdgeInsets _safePadding;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final minLeft = _safePadding.left + AppSpacing.s;
    final maxLeft =
        size.width - childSize.width - _safePadding.right - AppSpacing.s;
    final left = (_anchor.dx - childSize.width / 2)
        .clamp(minLeft, max(minLeft, maxLeft))
        .toDouble();
    final top = _anchor.dy - AppSpacing.xs - childSize.height;
    return Offset(left, max(_safePadding.top, top));
  }

  @override
  bool shouldRelayout(SeekPreviewLayoutDelegate oldDelegate) =>
      _anchor != oldDelegate._anchor ||
      _safePadding != oldDelegate._safePadding;
}
