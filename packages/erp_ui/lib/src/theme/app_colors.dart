import 'package:flutter/material.dart';

/// Brand palette: soft green-tinted paper, deep coconut green and lime.
///
/// Colour constant names are kept stable for existing call sites; the
/// `orange*` family now carries the green brand colour (deep green primary,
/// lime container).
abstract final class AppColors {
  static const Color charcoal = Color(0xFF14532D);
  static const Color charcoalSoft = Color(0xFF166534);
  static const Color charcoalDeep = Color(0xFF0C3B21);

  static const Color orange = Color(0xFF166534);
  static const Color orangeDeep = Color(0xFF14532D);
  static const Color orangeSoft = Color(0xFFDCFCE7);

  static const Color ivory = Color(0xFFF5F7F5);
  static const Color paper = Color(0xFFFFFFFF);
  static const Color paperMuted = Color(0xFFF8FBF8);
  static const Color ink = Color(0xFF17231B);
  static const Color inkMuted = Color(0xFF647067);
  static const Color line = Color(0xFFE4EAE5);

  /// Deep coconut green used for primary actions and the sidebar brand.
  static const Color green = Color(0xFF14532D);

  /// Mid leaf green for icons and secondary accents.
  static const Color leaf = Color(0xFF166534);

  /// Pale lime used for selected navigation and avatar chips.
  static const Color lime = Color(0xFFDCFCE7);

  /// Very light green wash for selected rows and icon boxes.
  static const Color mint = Color(0xFFEAF5ED);

  /// Icon-tile background.
  static const Color iconTint = Color(0xFFEEF7F0);

  static const Color success = Color(0xFF15803D);
  static const Color warning = Color(0xFFA16207);
  static const Color danger = Color(0xFFB42318);
  static const Color info = Color(0xFF166534);

  static const Color darkCanvas = Color(0xFF0B1710);
  static const Color darkSurface = Color(0xFF122019);
  static const Color darkSurfaceMuted = Color(0xFF1A2B21);
  static const Color darkLine = Color(0xFF26392C);
  static const Color darkInk = Color(0xFFF2F5F2);
  static const Color darkInkMuted = Color(0xFF9DB3A4);
}
