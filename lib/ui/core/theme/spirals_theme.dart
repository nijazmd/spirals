import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Architectural dark-luxury design tokens for Spirals.
abstract final class SpiralsColors {
  // Tiered dark obsidian surfaces
  static const Color canvas = Color(0xFF0A0B0D);
  static const Color surface = Color(0xFF111317);
  static const Color surfaceElevated = Color(0xFF171A20);
  static const Color surfaceInteractive = Color(0xFF1E222A);
  static const Color glassFill = Color(0xB814171D);
  static const Color navGlassFill = Color(0xCC121419);

  // Signature domain accents (vintage tube-amp copper + patina sage)
  static const Color accent = Color(0xFFD98A4E); // Burnished Amber / Copper
  static const Color accentSoft = Color(0xFFE6A573);
  static const Color sage = Color(0xFF6FA89B); // Repertoire / Mastered
  static const Color slateBlue = Color(0xFF8C9BB8); // Paused / Neutral-cool
  static const Color rose = Color(0xFFD16D6A); // Mistakes / Cancel

  // Typography hierarchy
  static const Color textPrimary = Color(0xFFF2F3F5);
  static const Color textSecondary = Color(0xFF9AA1AE);
  static const Color textMuted = Color(0xFF646B78);

  // Hairline borders
  static const Color hairline = Color(0x16FFFFFF);
  static const Color hairlineStrong = Color(0x28FFFFFF);

  // Category / status chip helpers (~12% fill, ~30% border)
  static Color chipFill(Color base) => base.withValues(alpha: 0.12);
  static Color chipBorder(Color base) => base.withValues(alpha: 0.30);
}

abstract final class SpiralsTheme {
  static ThemeData build() {
    final baseText = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.dark().textTheme,
    );

    final textTheme = baseText.copyWith(
      displayLarge: baseText.displayLarge?.copyWith(
        fontSize: 44,
        fontWeight: FontWeight.w300,
        letterSpacing: 1.5,
        color: SpiralsColors.textPrimary,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.3,
        color: SpiralsColors.textPrimary,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        color: SpiralsColors.textPrimary,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.15,
        color: SpiralsColors.textPrimary,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: SpiralsColors.textPrimary,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: SpiralsColors.textSecondary,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.6,
        color: SpiralsColors.textMuted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: SpiralsColors.canvas,
      colorScheme: const ColorScheme.dark(
        primary: SpiralsColors.accent,
        secondary: SpiralsColors.sage,
        surface: SpiralsColors.surface,
        error: SpiralsColors.rose,
        onPrimary: SpiralsColors.canvas,
        onSecondary: SpiralsColors.canvas,
        onSurface: SpiralsColors.textPrimary,
      ),
      textTheme: textTheme,
      dividerColor: SpiralsColors.hairline,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(
          color: SpiralsColors.textPrimary,
          size: 20,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SpiralsColors.surfaceElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        hintStyle: const TextStyle(
          color: SpiralsColors.textMuted,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: SpiralsColors.hairline,
            width: 0.5,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: SpiralsColors.hairline,
            width: 0.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: SpiralsColors.accent,
            width: 0.8,
          ),
        ),
      ),
    );
  }

  /// Tabular numeric style for timers, BPM readouts, and counters.
  static TextStyle monoMetric({
    double size = 24,
    FontWeight weight = FontWeight.w300,
    Color color = SpiralsColors.textPrimary,
    double letterSpacing = 1.0,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
