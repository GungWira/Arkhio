import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class MeshBackground extends StatelessWidget {
  final Widget child;

  const MeshBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(
            color: AppColors.canvasBase,
            child: CustomPaint(
              painter: _MeshAndGridPainter(),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _MeshAndGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final blobs = [
      (
        Offset(size.width * 0.90, size.height * 0.08),
        size.width * 0.72,
        AppColors.cyanBright.withValues(alpha: 0.20),
      ),
      (
        Offset(size.width * 0.10, size.height * 0.28),
        size.width * 0.85,
        const Color(0xFFBFDBFE).withValues(alpha: 0.56),
      ),
      (
        Offset(size.width * 0.86, size.height * 0.62),
        size.width * 0.80,
        const Color(0xFFDBEAFE).withValues(alpha: 0.65),
      ),
      (
        Offset(size.width * 0.18, size.height * 0.90),
        size.width * 0.72,
        const Color(0xFFE0F2FE).withValues(alpha: 0.58),
      ),
    ];

    for (final (center, radius, color) in blobs) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    // Subtle architectural dot grid
    final dotPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.07)
      ..style = PaintingStyle.fill;
    const spacing = 22.0;
    for (var x = spacing / 2; x < size.width; x += spacing) {
      for (var y = spacing / 2; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
