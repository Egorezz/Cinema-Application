import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

class CreditsRollDelegate extends SingleChildLayoutDelegate {
  CreditsRollDelegate({required this._distance}) : super(relayout: _distance);

  static const double _initialTravelFraction = 0.45;

  final ValueListenable<double> _distance;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tightFor(width: constraints.maxWidth);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final travel =
        (_distance.value + _initialTravelFraction * size.height) %
        (size.height + childSize.height);
    return Offset(0, size.height - travel);
  }

  @override
  bool shouldRelayout(CreditsRollDelegate oldDelegate) =>
      oldDelegate._distance != _distance;
}
