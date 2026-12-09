import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'kahaniq_colors.dart';

/// KAHANIQ typography scale:
/// - Inter for primary interface typography
/// - Playfair Display (refined serif) for selected story titles
abstract final class KahaniQTypography {
  static TextStyle displaySerif({
    double fontSize = 32,
    FontWeight fontWeight = FontWeight.w600,
    Color color = KahaniQColors.textPrimary,
    double height = 1.15,
  }) =>
      GoogleFonts.playfairDisplay(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        height: height,
        letterSpacing: -0.3,
      );

  static TextStyle screenHeading = GoogleFonts.inter(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: KahaniQColors.textPrimary,
    height: 1.25,
    letterSpacing: -0.4,
  );

  static TextStyle sectionHeading = GoogleFonts.inter(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    color: KahaniQColors.textPrimary,
    height: 1.3,
    letterSpacing: -0.2,
  );

  static TextStyle cardTitle = GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: KahaniQColors.textPrimary,
    height: 1.3,
  );

  static TextStyle body = GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: KahaniQColors.textPrimary,
    height: 1.5,
  );

  static TextStyle narrativeItalic = GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    fontStyle: FontStyle.italic,
    color: KahaniQColors.textSecondary,
    height: 1.55,
  );

  static TextStyle secondary = GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: KahaniQColors.textSecondary,
    height: 1.4,
  );

  static TextStyle metadata = GoogleFonts.inter(
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    color: KahaniQColors.textSecondary,
    height: 1.3,
  );
}
