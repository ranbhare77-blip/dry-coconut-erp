import 'package:flutter/material.dart';

/// Typography uses Manrope for Latin text and Noto Sans Devanagari for Marathi.
abstract final class AppTypography {
  static const String fontFamily = 'Manrope';
  static const List<String> fontFamilyFallback = <String>['NotoSansDevanagari'];

  static TextStyle style({
    required double size,
    required FontWeight weight,
    Color? color,
    double letterSpacing = 0,
    double height = 1.35,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextTheme textTheme(Color color) {
    return TextTheme(
      displayLarge: style(
        size: 56,
        weight: FontWeight.w800,
        color: color,
        letterSpacing: -1.8,
        height: 1.02,
      ),
      displayMedium: style(
        size: 44,
        weight: FontWeight.w800,
        color: color,
        letterSpacing: -1.4,
        height: 1.05,
      ),
      displaySmall: style(
        size: 36,
        weight: FontWeight.w800,
        color: color,
        letterSpacing: -1,
        height: 1.08,
      ),
      headlineLarge: style(
        size: 30,
        weight: FontWeight.w800,
        color: color,
        letterSpacing: -0.8,
        height: 1.15,
      ),
      headlineMedium: style(
        size: 26,
        weight: FontWeight.w800,
        color: color,
        letterSpacing: -0.6,
        height: 1.18,
      ),
      headlineSmall: style(
        size: 22,
        weight: FontWeight.w700,
        color: color,
        letterSpacing: -0.4,
        height: 1.25,
      ),
      titleLarge: style(
        size: 20,
        weight: FontWeight.w700,
        color: color,
        letterSpacing: -0.2,
        height: 1.3,
      ),
      titleMedium: style(
        size: 16,
        weight: FontWeight.w700,
        color: color,
        letterSpacing: 0,
        height: 1.35,
      ),
      titleSmall: style(
        size: 14,
        weight: FontWeight.w700,
        color: color,
        letterSpacing: 0.1,
        height: 1.4,
      ),
      bodyLarge: style(
        size: 16,
        weight: FontWeight.w500,
        color: color,
        letterSpacing: 0.1,
        height: 1.55,
      ),
      bodyMedium: style(
        size: 14,
        weight: FontWeight.w500,
        color: color,
        letterSpacing: 0.1,
        height: 1.5,
      ),
      bodySmall: style(
        size: 12.5,
        weight: FontWeight.w500,
        color: color,
        letterSpacing: 0.1,
        height: 1.45,
      ),
      labelLarge: style(
        size: 14,
        weight: FontWeight.w700,
        color: color,
        letterSpacing: 0.2,
        height: 1.3,
      ),
      labelMedium: style(
        size: 12,
        weight: FontWeight.w700,
        color: color,
        letterSpacing: 0.3,
        height: 1.3,
      ),
      labelSmall: style(
        size: 11,
        weight: FontWeight.w800,
        color: color,
        letterSpacing: 0.7,
        height: 1.3,
      ),
    );
  }
}
