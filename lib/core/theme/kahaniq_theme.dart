import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'kahaniq_colors.dart';
import 'kahaniq_spacing.dart';

abstract final class KahaniQTheme {
  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: KahaniQColors.background,
      iconTheme: const IconThemeData(color: KahaniQColors.textPrimary),
      colorScheme: const ColorScheme.dark(
        primary: KahaniQColors.brandAccent,
        secondary: KahaniQColors.secondaryAccent,
        tertiary: KahaniQColors.goldAccent,
        surface: KahaniQColors.card,
        onPrimary: KahaniQColors.background,
        onSurface: KahaniQColors.textPrimary,
        outline: KahaniQColors.border,
        error: KahaniQColors.error,
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: KahaniQColors.textPrimary,
        displayColor: KahaniQColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: KahaniQColors.background,
        foregroundColor: KahaniQColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        color: KahaniQColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KahaniQSpacing.radiusLg),
          side: const BorderSide(color: KahaniQColors.border, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: KahaniQColors.border,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: KahaniQColors.secondaryBackground,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(KahaniQSpacing.radiusXl),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KahaniQColors.card,
        hintStyle: const TextStyle(color: KahaniQColors.textMuted, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KahaniQSpacing.radiusMd),
          borderSide: const BorderSide(color: KahaniQColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KahaniQSpacing.radiusMd),
          borderSide: const BorderSide(color: KahaniQColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KahaniQSpacing.radiusMd),
          borderSide: const BorderSide(color: KahaniQColors.brandAccent, width: 1.2),
        ),
      ),
    );
  }
}
