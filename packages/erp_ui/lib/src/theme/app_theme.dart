import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Application themes for Windows and Android.
abstract final class AppTheme {
  static final ThemeData light = _build(
    scheme: _lightScheme,
    canvas: AppColors.ivory,
    brightness: Brightness.light,
  );

  static final ThemeData dark = _build(
    scheme: _darkScheme,
    canvas: AppColors.darkCanvas,
    brightness: Brightness.dark,
  );

  static final ColorScheme _lightScheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.orange,
        brightness: Brightness.light,
      ).copyWith(
        primary: AppColors.orangeDeep,
        onPrimary: Colors.white,
        primaryContainer: AppColors.orangeSoft,
        onPrimaryContainer: const Color(0xFF4A1900),
        secondary: AppColors.charcoal,
        onSecondary: Colors.white,
        secondaryContainer: const Color(0xFFE8E5DD),
        onSecondaryContainer: AppColors.charcoal,
        surface: AppColors.paper,
        onSurface: AppColors.ink,
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: AppColors.paperMuted,
        surfaceContainer: const Color(0xFFF1EFE9),
        surfaceContainerHigh: const Color(0xFFEBE8E0),
        surfaceContainerHighest: AppColors.line,
        outline: const Color(0xFFB8B3A8),
        outlineVariant: AppColors.line,
        error: AppColors.danger,
        onError: Colors.white,
        errorContainer: const Color(0xFFF9DEDC),
        onErrorContainer: const Color(0xFF410E0B),
      );

  static final ColorScheme _darkScheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.orange,
        brightness: Brightness.dark,
      ).copyWith(
        primary: AppColors.orange,
        onPrimary: const Color(0xFF2A1200),
        primaryContainer: const Color(0xFF5A2700),
        onPrimaryContainer: const Color(0xFFFFDCC7),
        secondary: const Color(0xFFC7CBC6),
        onSecondary: AppColors.charcoal,
        secondaryContainer: const Color(0xFF343A3D),
        onSecondaryContainer: AppColors.darkInk,
        surface: AppColors.darkSurface,
        onSurface: AppColors.darkInk,
        surfaceContainerLowest: const Color(0xFF0C0F10),
        surfaceContainerLow: AppColors.darkCanvas,
        surfaceContainer: const Color(0xFF1D2225),
        surfaceContainerHigh: const Color(0xFF242A2D),
        surfaceContainerHighest: const Color(0xFF2B3235),
        outline: const Color(0xFF7A8480),
        outlineVariant: AppColors.darkLine,
        error: const Color(0xFFFFB4AB),
        onError: const Color(0xFF690005),
        errorContainer: const Color(0xFF93000A),
        onErrorContainer: const Color(0xFFFFDAD6),
      );

  static ThemeData _build({
    required ColorScheme scheme,
    required Color canvas,
    required Brightness brightness,
  }) {
    final isDark = brightness == Brightness.dark;
    final textTheme = AppTypography.textTheme(scheme.onSurface);
    final controlShape = RoundedRectangleBorder(borderRadius: AppRadii.control);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      canvasColor: scheme.surface,
      primaryColor: scheme.primary,
      fontFamily: AppTypography.fontFamily,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkRipple.splashFactory,
      dividerColor: scheme.outlineVariant,
      focusColor: scheme.primary.withValues(alpha: 0.12),
      hoverColor: scheme.primary.withValues(alpha: 0.05),
      highlightColor: scheme.primary.withValues(alpha: 0.08),
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 20),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 14,
        ),
        hintStyle: AppTypography.style(
          size: 14,
          weight: FontWeight.w500,
          color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
        ),
        labelStyle: AppTypography.style(
          size: 14,
          weight: FontWeight.w500,
          color: scheme.onSurfaceVariant,
        ),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 46)),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(controlShape),
          textStyle: WidgetStatePropertyAll<TextStyle>(
            AppTypography.style(size: 14, weight: FontWeight.w700),
          ),
          backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.disabled)) {
              return scheme.onSurface.withValues(alpha: 0.12);
            }
            return scheme.primary;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.disabled)) {
              return scheme.onSurface.withValues(alpha: 0.38);
            }
            return scheme.onPrimary;
          }),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 46)),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(controlShape),
          textStyle: WidgetStatePropertyAll<TextStyle>(
            AppTypography.style(size: 14, weight: FontWeight.w700),
          ),
          foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.disabled)) {
              return scheme.onSurface.withValues(alpha: 0.38);
            }
            return scheme.onSurface;
          }),
          side: WidgetStateProperty.resolveWith<BorderSide?>((states) {
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              );
            }
            return BorderSide(color: scheme.outlineVariant);
          }),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 40)),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(horizontal: AppSpacing.md),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(controlShape),
          textStyle: WidgetStatePropertyAll<TextStyle>(
            AppTypography.style(size: 14, weight: FontWeight.w700),
          ),
          foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.disabled)) {
              return scheme.onSurface.withValues(alpha: 0.38);
            }
            return scheme.primary;
          }),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        elevation: 0,
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          final selected = states.contains(WidgetState.selected);
          return AppTypography.style(
            size: 11.5,
            weight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            letterSpacing: 0.2,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: AppTypography.style(
          size: 13.5,
          weight: FontWeight.w600,
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 450),
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(6),
        ),
        textStyle: AppTypography.style(
          size: 12,
          weight: FontWeight.w600,
          color: scheme.onInverseSurface,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: AppTypography.style(
          size: 13.5,
          weight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHigh,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: 0.22),
        selectionHandleColor: scheme.primary,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll<Color>(
          scheme.outline.withValues(alpha: isDark ? 0.65 : 0.5),
        ),
        thickness: const WidgetStatePropertyAll<double>(6),
        radius: const Radius.circular(8),
      ),
    );
  }
}
