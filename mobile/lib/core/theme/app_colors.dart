import 'package:flutter/material.dart';

/// Design tokens & color constants for SmartPark Kampus
/// Mapped from Figma design system tokens (tmp/uiux/uiux/styles.css)
class AppColors {
  // Surfaces
  static const Color spBg = Color(0xFFF8F9FF);
  static const Color spSurface = Color(0xFFFFFFFF);
  static const Color spNavy = Color(0xFF0F172A);
  static const Color spSlate = Color(0xFF475569);

  // Ink (Text & Icon colors)
  static const Color spInk = Color(0xFF0B1C30);
  static const Color spInk2 = Color(0xFF42474F);
  static const Color spInk3 = Color(0xFF64748B);
  static const Color spInk4 = Color(0xFF727780);
  static const Color spInkStrong = Color(0xFF001D31);

  // Brand Blues
  static const Color spPrimary = Color(0xFF00355A);
  static const Color spPrimary600 = Color(0xFF006398);
  static const Color spPrimary700 = Color(0xFF154C79);
  static const Color spPrimary800 = Color(0xFF004B73);

  // Blue Tints: tiga tingkat saja, dipakai menurut kedekatan dengan latar.
  static const Color spTint1 = Color(0xFFEFF4FF);
  static const Color spTint2 = Color(0xFFE5EEFF);
  static const Color spTint3 = Color(0xFFDCE9FF);
  static const Color spTint4 = spTint3;
  static const Color spTint5 = spTint3;
  static const Color spInfoBg = spTint1;
  static const Color spInfoBorder = spTint3;
  static const Color spInfoDot = spPrimary600;
  // Borders
  static const Color spBorder = Color(0xFFE2E8F0);
  static const Color spBorderSoft = Color(0x99DCE9FF);
  static const Color spBorderMid = Color(0x80C2C7D0);
  static const Color spNeutralBg = Color(0xFFF1F5F9);
  // Status
  static const Color spDanger = Color(0xFFBA1A1A);
  static const Color spDangerBg = Color(0xFFFFDAD6);
  static const Color spDangerInk = Color(0xFF93000A);
  static const Color spSuccess = Color(0xFF059669);
  static const Color spSuccessBg = Color(0xFFECFDF5);
  static const Color spSuccessInk = Color(0xFF047857);
  static const Color spWarn = Color(0xFFB45309);
  static const Color spWarnInk = Color(0xFF92400E);
  static const Color spWarnBg = Color(0xFFFFFBEB);
  static const Color spScan = Color(0xFF5BB8FE);
}
