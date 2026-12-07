import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTypography {
  const AppTypography._();

  static TextStyle displayStat({Color color = AppColors.inkPrimary}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.5,
        color: color,
      );

  static TextStyle pageTitle({Color color = AppColors.inkPrimary}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -0.35,
        color: color,
      );

  static TextStyle sectionTitle({Color color = AppColors.inkPrimary}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: color,
      );

  static TextStyle cardTitle({Color color = AppColors.inkPrimary}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: color,
      );

  static TextStyle body({Color color = AppColors.inkSecondary}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: color,
      );

  static TextStyle caption({Color color = AppColors.inkSecondary}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: color,
      );

  static TextStyle monoData({
    Color color = AppColors.inkSecondary,
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      GoogleFonts.jetBrainsMono(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: 1.3,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
