import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

enum WindowClass { compact, medium, expanded }

/// Material 3-style window classes used by the adaptive shell.
abstract final class AppBreakpoints {
  static const double medium = 840;
  static const double expanded = 1200;

  static WindowClass of(BuildContext context) =>
      fromWidth(MediaQuery.sizeOf(context).width);

  static WindowClass fromWidth(double width) {
    if (width >= expanded) {
      return WindowClass.expanded;
    }
    if (width >= medium) {
      return WindowClass.medium;
    }
    return WindowClass.compact;
  }
}

extension ResponsiveContext on BuildContext {
  WindowClass get windowClass => AppBreakpoints.of(this);

  bool get isCompact => windowClass == WindowClass.compact;

  EdgeInsets get pagePadding {
    switch (windowClass) {
      case WindowClass.compact:
        return AppSpacing.pageCompact;
      case WindowClass.medium:
        return AppSpacing.pageMedium;
      case WindowClass.expanded:
        return AppSpacing.pageExpanded;
    }
  }
}

/// A wrap-based grid that avoids slivers and works in scroll views.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.compactColumns = 1,
    this.mediumColumns = 2,
    this.expandedColumns = 3,
    this.spacing = AppSpacing.lg,
    this.runSpacing = AppSpacing.lg,
  });

  final List<Widget> children;
  final int compactColumns;
  final int mediumColumns;
  final int expandedColumns;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }
    final columns = switch (AppBreakpoints.of(context)) {
      WindowClass.compact => compactColumns.clamp(1, 12).toInt(),
      WindowClass.medium => mediumColumns.clamp(1, 12).toInt(),
      WindowClass.expanded => expandedColumns.clamp(1, 12).toInt(),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (!width.isFinite || width <= 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (var i = 0; i < children.length; i++) ...<Widget>[
                children[i],
                if (i != children.length - 1) SizedBox(height: runSpacing),
              ],
            ],
          );
        }
        final itemWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: <Widget>[
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}
