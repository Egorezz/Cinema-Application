import 'dart:math' as math;

import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:cinema_app/core/ui/theme/app_spacing.dart';
import 'package:flutter/widgets.dart';

/// Centers page content horizontally, limits its width and applies the
/// horizontal page padding of the current [ScreenSize].
class ContentContainer extends StatelessWidget {
  const ContentContainer({
    required this._child,
    super.key,
    this._maxWidth = defaultMaxWidth,
  });

  static const double defaultMaxWidth = 1440;

  final Widget _child;
  final double _maxWidth;

  static double _paddingOf(BuildContext context) =>
      switch (context.screenSize) {
        ScreenSize.mobile => AppSpacing.m,
        ScreenSize.tablet => AppSpacing.l,
        ScreenSize.desktop => AppSpacing.xl,
      };

  static double horizontalInsetsFor(BuildContext context, double width) =>
      _paddingOf(context) + math.max(0, (width - defaultMaxWidth) / 2);

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = _paddingOf(context);
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: _maxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: _child,
        ),
      ),
    );
  }
}
