// app_theme.dart — Selfex design system
// PRD.md §6.2: Color Palette & Typography

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

/// Provider to track current theme mode
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light);

/// Extension to easily access colors from BuildContext
extension ThemeColorsExt on BuildContext {
  SelfexThemeColors get colors => Theme.of(this).extension<SelfexThemeColors>()!;
}

/// Custom theme extension for Selfex specific colors
class SelfexThemeColors extends ThemeExtension<SelfexThemeColors> {
  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color accent;
  final Color accentWarm;
  final Color uploadActive;
  final Color error;
  final Color textPrimary;
  final Color textSecondary;
  final Color textHint;
  final Color shimmerBase;
  final Color shimmerHighlight;
  final Color divider;
  final Color overlay;
  final Color uploadRing;
  final Color uploadRingComplete;

  const SelfexThemeColors({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.accent,
    required this.accentWarm,
    required this.uploadActive,
    required this.error,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.divider,
    required this.overlay,
    required this.uploadRing,
    required this.uploadRingComplete,
  });

  @override
  ThemeExtension<SelfexThemeColors> copyWith({
    Color? background,
    Color? surface,
    Color? surfaceVariant,
    Color? accent,
    Color? accentWarm,
    Color? uploadActive,
    Color? error,
    Color? textPrimary,
    Color? textSecondary,
    Color? textHint,
    Color? shimmerBase,
    Color? shimmerHighlight,
    Color? divider,
    Color? overlay,
    Color? uploadRing,
    Color? uploadRingComplete,
  }) {
    return SelfexThemeColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      accent: accent ?? this.accent,
      accentWarm: accentWarm ?? this.accentWarm,
      uploadActive: uploadActive ?? this.uploadActive,
      error: error ?? this.error,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textHint: textHint ?? this.textHint,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
      divider: divider ?? this.divider,
      overlay: overlay ?? this.overlay,
      uploadRing: uploadRing ?? this.uploadRing,
      uploadRingComplete: uploadRingComplete ?? this.uploadRingComplete,
    );
  }

  @override
  ThemeExtension<SelfexThemeColors> lerp(
      covariant ThemeExtension<SelfexThemeColors>? other, double t) {
    if (other is! SelfexThemeColors) return this;
    return SelfexThemeColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentWarm: Color.lerp(accentWarm, other.accentWarm, t)!,
      uploadActive: Color.lerp(uploadActive, other.uploadActive, t)!,
      error: Color.lerp(error, other.error, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textHint: Color.lerp(textHint, other.textHint, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight: Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      overlay: Color.lerp(overlay, other.overlay, t)!,
      uploadRing: Color.lerp(uploadRing, other.uploadRing, t)!,
      uploadRingComplete: Color.lerp(uploadRingComplete, other.uploadRingComplete, t)!,
    );
  }

  static const dark = SelfexThemeColors(
    background: Color(0xFF0D0F12),
    surface: Color(0xFF161B22),
    surfaceVariant: Color(0xFF1E2530),
    accent: Color(0xFF4A9EFF),
    accentWarm: Color(0xFFF5A623),
    uploadActive: Color(0xFF3DDB85),
    error: Color(0xFFFF6B6B),
    textPrimary: Color(0xFFF0F2F5),
    textSecondary: Color(0xFF8B95A1),
    textHint: Color(0xFF4A5568),
    shimmerBase: Color(0xFF1E2530),
    shimmerHighlight: Color(0xFF2D3748),
    divider: Color(0xFF2D3748),
    overlay: Color(0x80000000),
    uploadRing: Color(0x994A9EFF),
    uploadRingComplete: Color(0x993DDB85),
  );

  static const light = SelfexThemeColors(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF4F6F8),
    surfaceVariant: Color(0xFFE2E8F0),
    accent: Color(0xFF105BFB),
    accentWarm: Color(0xFFD68F13),
    uploadActive: Color(0xFF1EA15D),
    error: Color(0xFFE53E3E),
    textPrimary: Color(0xFF1A202C),
    textSecondary: Color(0xFF718096),
    textHint: Color(0xFFA0AEC0),
    shimmerBase: Color(0xFFEDF2F7),
    shimmerHighlight: Color(0xFFE2E8F0),
    divider: Color(0xFFE2E8F0),
    overlay: Color(0x33000000),
    uploadRing: Color(0x66105BFB),
    uploadRingComplete: Color(0x661EA15D),
  );
}

abstract class SelfexTextStyles {
  /// Timeline date section header — Inter 600, 30sp, generous spacing
  static TextStyle dateHeader(BuildContext context) =>
      GoogleFonts.inter(
        fontSize: 30,
        fontWeight: FontWeight.w600,
        color: context.colors.textPrimary,
        letterSpacing: 0.5,
        height: 1.2,
      );

  /// Memory card title
  static TextStyle cardTitle(BuildContext context) =>
      GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: context.colors.textPrimary,
      );

  /// Card metadata (location, date)
  static TextStyle cardMeta(BuildContext context) =>
      GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w300,
        color: context.colors.textSecondary,
        letterSpacing: 0.3,
      );

  /// Camera mode label (VIDEO / PHOTO / BURST)
  static TextStyle modeLabel(BuildContext context) =>
      GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: context.colors.textPrimary,
        letterSpacing: 2.5,
      );

  /// Auth screen headline
  static TextStyle authHeadline(BuildContext context) =>
      GoogleFonts.inter(
        fontSize: 32,
        fontWeight: FontWeight.w300,
        color: context.colors.textPrimary,
        letterSpacing: -0.5,
        height: 1.1,
      );

  /// Body text
  static TextStyle body(BuildContext context) =>
      GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: context.colors.textPrimary,
        height: 1.5,
      );

  /// Caption
  static TextStyle caption(BuildContext context) =>
      GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w300,
        color: context.colors.textSecondary,
      );

  /// Button label
  static TextStyle button(BuildContext context) =>
      GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: context.colors.textPrimary,
        letterSpacing: 0.3,
      );
}

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      extensions: const <ThemeExtension<dynamic>>[
        SelfexThemeColors.dark,
      ],
      scaffoldBackgroundColor: SelfexThemeColors.dark.background,
      colorScheme: ColorScheme.dark(
        surface: SelfexThemeColors.dark.surface,
        primary: SelfexThemeColors.dark.accent,
        secondary: SelfexThemeColors.dark.accentWarm,
        error: SelfexThemeColors.dark.error,
        onSurface: SelfexThemeColors.dark.textPrimary,
        onPrimary: SelfexThemeColors.dark.background,
      ),
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.dark().textTheme,
      ).apply(
        bodyColor: SelfexThemeColors.dark.textPrimary,
        displayColor: SelfexThemeColors.dark.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: SelfexThemeColors.dark.textPrimary),
        titleTextStyle: TextStyle(
          color: SelfexThemeColors.dark.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: SelfexThemeColors.dark.divider,
        thickness: 0.5,
      ),
      iconTheme: IconThemeData(
        color: SelfexThemeColors.dark.textSecondary,
        size: 22,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: SelfexThemeColors.dark.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SelfexThemeColors.dark.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: SelfexThemeColors.dark.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: SelfexThemeColors.dark.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: SelfexThemeColors.dark.accent, width: 1.5),
        ),
        labelStyle: TextStyle(color: SelfexThemeColors.dark.textSecondary),
        hintStyle: TextStyle(color: SelfexThemeColors.dark.textHint),
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      extensions: const <ThemeExtension<dynamic>>[
        SelfexThemeColors.light,
      ],
      scaffoldBackgroundColor: SelfexThemeColors.light.background,
      colorScheme: ColorScheme.light(
        surface: SelfexThemeColors.light.surface,
        primary: SelfexThemeColors.light.accent,
        secondary: SelfexThemeColors.light.accentWarm,
        error: SelfexThemeColors.light.error,
        onSurface: SelfexThemeColors.light.textPrimary,
        onPrimary: Colors.white,
      ),
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.light().textTheme,
      ).apply(
        bodyColor: SelfexThemeColors.light.textPrimary,
        displayColor: SelfexThemeColors.light.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: SelfexThemeColors.light.textPrimary),
        titleTextStyle: TextStyle(
          color: SelfexThemeColors.light.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: SelfexThemeColors.light.divider,
        thickness: 0.5,
      ),
      iconTheme: IconThemeData(
        color: SelfexThemeColors.light.textSecondary,
        size: 22,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: SelfexThemeColors.light.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SelfexThemeColors.light.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: SelfexThemeColors.light.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: SelfexThemeColors.light.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: SelfexThemeColors.light.accent, width: 1.5),
        ),
        labelStyle: TextStyle(color: SelfexThemeColors.light.textSecondary),
        hintStyle: TextStyle(color: SelfexThemeColors.light.textHint),
      ),
    );
  }
}
