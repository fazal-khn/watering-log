import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:watering_log/theme/app_theme.dart';

class HealthIndicator extends StatelessWidget {
  const HealthIndicator({
    super.key,
    required this.health,
    this.size = 60,
  });

  /// Health score from 0.0 to 1.0.
  final double health;

  /// Diameter of the indicator in logical pixels.
  final double size;

  static Color healthColor(double health) {
    if (health > 0.7) return AppTheme.primaryGreen;
    if (health >= 0.4) return Colors.orange;
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    final clampedHealth = health.clamp(0.0, 1.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clampedHealth),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, child) {
        final color = healthColor(animatedValue);
        final percentage = (animatedValue * 100).round();

        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Painted arc
              CustomPaint(
                size: Size(size, size),
                painter: _HealthArcPainter(
                  progress: animatedValue,
                  color: color,
                  trackColor: trackColor,
                  strokeWidth: size * 0.1,
                ),
              ),

              // Percentage text
              Text(
                '$percentage%',
                style: GoogleFonts.outfit(
                  fontSize: size * 0.24,
                  fontWeight: FontWeight.w700,
                  color: color,
                  height: 1,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HealthArcPainter extends CustomPainter {
  _HealthArcPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    // Foreground arc
    if (progress > 0) {
      final sweepAngle = 2 * math.pi * progress;
      const startAngle = -math.pi / 2; // Start from top

      final arcRect = Rect.fromCircle(center: center, radius: radius);

      final arcPaint = Paint()
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + sweepAngle,
          colors: [
            color.withValues(alpha: 0.6),
            color,
          ],
          stops: const [0.0, 1.0],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(arcRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        arcRect,
        startAngle,
        sweepAngle,
        false,
        arcPaint,
      );

      // Glow at the tip
      final tipAngle = startAngle + sweepAngle;
      final tipX = center.dx + radius * math.cos(tipAngle);
      final tipY = center.dy + radius * math.sin(tipAngle);

      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

      canvas.drawCircle(Offset(tipX, tipY), strokeWidth * 0.6, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HealthArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
