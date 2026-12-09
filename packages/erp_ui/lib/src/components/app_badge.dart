import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

enum AppBadgeTone { neutral, orange, success, warning, danger, info }

/// Small status pill for phases, sync state and accounting status.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.tone = AppBadgeTone.neutral,
    this.icon,
  });

  final String label;
  final AppBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colors = _colorsFor(tone, theme, isDark);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon!, size: 12.5, color: colors.foreground),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: AppTypography.style(
              size: 11,
              weight: FontWeight.w700,
              color: colors.foreground,
              letterSpacing: 0.2,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  static _BadgeColors _colorsFor(
    AppBadgeTone tone,
    ThemeData theme,
    bool isDark,
  ) {
    switch (tone) {
      case AppBadgeTone.neutral:
        return _BadgeColors(
          foreground: theme.colorScheme.onSurfaceVariant,
          background: theme.colorScheme.surfaceContainerHigh,
        );
      case AppBadgeTone.orange:
        return _BadgeColors(
          foreground: theme.colorScheme.primary,
          background: theme.colorScheme.primaryContainer,
        );
      case AppBadgeTone.success:
        final foreground = isDark ? const Color(0xFF8BE3B4) : AppColors.success;
        return _BadgeColors(
          foreground: foreground,
          background: foreground.withValues(alpha: isDark ? 0.14 : 0.1),
        );
      case AppBadgeTone.warning:
        final foreground = isDark
            ? const Color(0xFFF2C270)
            : const Color(0xFF8A5200);
        return _BadgeColors(
          foreground: foreground,
          background: foreground.withValues(alpha: isDark ? 0.14 : 0.1),
        );
      case AppBadgeTone.danger:
        final foreground = isDark ? const Color(0xFFFFB4AB) : AppColors.danger;
        return _BadgeColors(
          foreground: foreground,
          background: foreground.withValues(alpha: isDark ? 0.14 : 0.1),
        );
      case AppBadgeTone.info:
        final foreground = isDark
            ? const Color(0xFF8CCBEA)
            : const Color(0xFF1F5F80);
        return _BadgeColors(
          foreground: foreground,
          background: foreground.withValues(alpha: isDark ? 0.14 : 0.1),
        );
    }
  }
}

final class _BadgeColors {
  const _BadgeColors({required this.foreground, required this.background});

  final Color foreground;
  final Color background;
}
