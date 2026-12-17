import 'package:cinema_app/core/ui/breakpoints.dart';
import 'package:material_ui/material_ui.dart';

extension PhoneScreenX on BuildContext {
  bool get isPhoneScreen =>
      MediaQuery.sizeOf(this).shortestSide < Breakpoints.tabletMin;
}
