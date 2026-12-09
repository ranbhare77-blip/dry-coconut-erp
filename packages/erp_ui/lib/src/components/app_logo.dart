import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// The coconut mark, painted at any size without raster assets.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Dry Coconut ERP',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: const _BrandMarkPainter()),
      ),
    );
  }
}

/// Brand mark plus wordmark. Use [onDark] on the charcoal navigation rail.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.markSize = 40,
    this.showWordmark = true,
    this.onDark = false,
  });

  final double markSize;
  final bool showWordmark;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleColor = onDark ? AppColors.darkInk : theme.colorScheme.onSurface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        BrandMark(size: markSize),
        if (showWordmark) ...<Widget>[
          const SizedBox(width: 11),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Dry Coconut',
                style: AppTypography.style(
                  size: 15.5,
                  weight: FontWeight.w800,
                  color: titleColor,
                  letterSpacing: -0.3,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'TRADING ERP',
                style: AppTypography.style(
                  size: 9,
                  weight: FontWeight.w800,
                  color: AppColors.orange,
                  letterSpacing: 1.25,
                  height: 1,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final extent = size.shortestSide;
    final rect = Rect.fromLTWH(0, 0, extent, extent);
    final background = RRect.fromRectAndRadius(
      rect,
      Radius.circular(extent * 0.23),
    );
    final backgroundPaint = Paint()
      ..shader = const LinearGradient(
        colors: <Color>[Color(0xFF262B2E), Color(0xFF101315)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);
    canvas.drawRRect(background, backgroundPaint);

    final center = Offset(extent * 0.49, extent * 0.56);
    final radius = extent * 0.3;
    final nutRect = Rect.fromCircle(center: center, radius: radius);
    final nutPaint = Paint()
      ..shader = const LinearGradient(
        colors: <Color>[
          Color(0xFFFF964F),
          Color(0xFFF26B1D),
          Color(0xFFC84805),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(nutRect);
    canvas.drawCircle(center, radius, nutPaint);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.82),
      3.45,
      1.1,
      false,
      Paint()
        ..color = const Color(0xFFFFB27D).withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = extent * 0.02
        ..strokeCap = StrokeCap.round,
    );

    final dotPaint = Paint()..color = const Color(0xFF171A1C);
    final dotRadius = extent * 0.04;
    canvas.drawCircle(
      center + Offset(-extent * 0.086, -extent * 0.055),
      dotRadius,
      dotPaint,
    );
    canvas.drawCircle(center + Offset(0, -extent * 0.082), dotRadius, dotPaint);
    canvas.drawCircle(
      center + Offset(extent * 0.086, -extent * 0.055),
      dotRadius,
      dotPaint,
    );

    final leaf = Path()
      ..moveTo(extent * 0.6, extent * 0.4)
      ..cubicTo(
        extent * 0.72,
        extent * 0.3,
        extent * 0.84,
        extent * 0.28,
        extent * 0.92,
        extent * 0.3,
      )
      ..cubicTo(
        extent * 0.89,
        extent * 0.41,
        extent * 0.78,
        extent * 0.48,
        extent * 0.68,
        extent * 0.47,
      )
      ..cubicTo(
        extent * 0.64,
        extent * 0.47,
        extent * 0.6,
        extent * 0.45,
        extent * 0.6,
        extent * 0.4,
      )
      ..close();
    final leafPaint = Paint()
      ..shader = const LinearGradient(
        colors: <Color>[Color(0xFFFBF7EF), Color(0xFFD9DDD3)],
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
      ).createShader(rect);
    canvas.drawPath(leaf, leafPaint);

    final vein = Path()
      ..moveTo(extent * 0.61, extent * 0.43)
      ..cubicTo(
        extent * 0.72,
        extent * 0.38,
        extent * 0.82,
        extent * 0.34,
        extent * 0.89,
        extent * 0.32,
      );
    canvas.drawPath(
      vein,
      Paint()
        ..color = const Color(0xFF171A1C).withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = extent * 0.014
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) => false;
}
