import 'package:flutter/painting.dart';

/// Light palette of the app. The only place with raw color values.
abstract final class AppColors {
  static const primary = Color(0xFFC62828);
  static const onPrimary = Color(0xFFFFFFFF);
  static const background = Color(0xFFF7F7F9);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFEFEFF3);
  static const textPrimary = Color(0xFF1C1B1F);
  static const textSecondary = Color(0xFF63626B);
  static const border = Color(0xFFD5D4DC);
  static const shadow = Color(0x14000000);
  static const error = Color(0xFFB3261E);
  static const skeleton = Color(0xFFE3E3E8);
  static const header = Color(0xFF121214);
  static const onHeader = Color(0xFFFFFFFF);
  static const onHeaderMuted = Color(0xFFB4B3BC);
  static const onHeaderAccent = Color(0xFFFF6B66);
  static const onHeaderDanger = Color(0xFFFF8A85);
  static const headerMenu = Color(0xFF1A1A1E);
  static const headerMenuRaised = Color(0xFF222227);
  static const headerMenuBorder = Color(0xFF2E2E34);
  static const headerMenuHover = Color(0xFF2A2A30);
  static const accent = Color(0xFFE53935);
  static const playerBackground = Color(0xFF000000);
  static const onPlayer = Color(0xFFFFFFFF);
  static const playerScrim = Color(0xB3000000);
  static const playerScrimClear = Color(0x00000000);
}
