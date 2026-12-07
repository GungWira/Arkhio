import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Bespoke 2x2 Quarter-Arc brand mark for Arkhio.
class ArkhioBrandMark extends StatelessWidget {
  final double size;
  final bool darkSurface;

  const ArkhioBrandMark({
    super.key,
    this.size = 36,
    this.darkSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.25),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _BrandMarkPainter(darkSurface: darkSurface),
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  final bool darkSurface;

  const _BrandMarkPainter({required this.darkSurface});

  @override
  void paint(Canvas canvas, Size size) {
    final half = size.width / 2;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = darkSurface ? const Color(0xFF122854) : AppColors.canvasBase,
    );

    final cobalt = Paint()
      ..color = darkSurface ? const Color(0xFF2B72FF) : AppColors.primary;
    final cyan = Paint()..color = AppColors.cyanBright;
    final accent = Paint()
      ..color = darkSurface ? AppColors.primarySoft : AppColors.deepNavy;

    // Top-left quarter arc (center at bottom-right of top-left cell)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(half, half), radius: half),
      math.pi,
      math.pi / 2,
      true,
      cobalt,
    );

    // Top-right quarter arc (center at top-left of top-right cell)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(half, 0), radius: half),
      0,
      math.pi / 2,
      true,
      cyan,
    );

    // Bottom-left quarter arc (center at bottom-left of bottom-left cell)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(0, size.height), radius: half),
      -math.pi / 2,
      math.pi / 2,
      true,
      accent,
    );

    // Bottom-right quarter arc (center at top-left of bottom-right cell)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(half, half), radius: half),
      0,
      math.pi / 2,
      true,
      cobalt,
    );
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) =>
      oldDelegate.darkSurface != darkSurface;
}

/// Decorative Quarter-Arc corner composition for hero cards.
class HeroCornerAccent extends StatelessWidget {
  final double size;

  const HeroCornerAccent({super.key, this.size = 76});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _HeroCornerPainter()),
    );
  }
}

class _HeroCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final half = size.width / 2;

    canvas.drawArc(
      Rect.fromCircle(center: Offset(half, 0), radius: half),
      0,
      math.pi / 2,
      true,
      Paint()..color = AppColors.cyanBright.withValues(alpha: 0.42),
    );

    canvas.drawArc(
      Rect.fromCircle(center: Offset(half, half), radius: half),
      0,
      math.pi / 2,
      true,
      Paint()..color = AppColors.primary.withValues(alpha: 0.20),
    );

    canvas.drawArc(
      Rect.fromCircle(center: Offset(size.width * 0.75, half * 0.5), radius: half * 0.5),
      0,
      math.pi / 2,
      true,
      Paint()..color = AppColors.deepNavy.withValues(alpha: 0.88),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Deterministic flat geometric book cover tile generated from ISBN/title hash,
/// or displays an uploaded local cover photo when [coverPath] is provided.
class BookCoverTile extends StatelessWidget {
  final String seed;
  final String? coverPath;
  final double width;
  final double height;

  const BookCoverTile({
    super.key,
    required this.seed,
    this.coverPath,
    this.width = 46,
    this.height = 58,
  });

  int get _variant => seed.codeUnits.fold<int>(0, (sum, c) => sum + c) % 4;

  @override
  Widget build(BuildContext context) {
    final hasFile = coverPath != null &&
        coverPath!.isNotEmpty &&
        File(coverPath!).existsSync();

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepNavy.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: hasFile
            ? Image.file(
                File(coverPath!),
                width: width,
                height: height,
                fit: BoxFit.cover,
              )
            : CustomPaint(
                painter: _BookCoverPainter(variant: _variant),
              ),
      ),
    );
  }
}

class _BookCoverPainter extends CustomPainter {
  final int variant;

  const _BookCoverPainter({required this.variant});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    switch (variant) {
      case 0:
        canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.deepNavy);
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: w),
          0,
          math.pi / 2,
          true,
          Paint()..color = AppColors.primary,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w, h), radius: w * 0.78),
          math.pi,
          math.pi / 2,
          true,
          Paint()..color = AppColors.cyanBright,
        );
        break;
      case 1:
        canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.primary);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w * 0.5, 0), radius: w * 0.5),
          0,
          math.pi / 2,
          true,
          Paint()..color = AppColors.cyanBright,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(0, h), radius: w * 0.55),
          -math.pi / 2,
          math.pi / 2,
          true,
          Paint()..color = AppColors.deepNavy,
        );
        canvas.drawCircle(
          Offset(w * 0.75, h * 0.78),
          w * 0.16,
          Paint()..color = AppColors.primarySoft,
        );
        break;
      case 2:
        canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.primarySoft);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.22, h * 0.20, w * 0.22, h * 0.62),
            Radius.circular(w * 0.11),
          ),
          Paint()..color = AppColors.deepNavy,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.54, h * 0.30, w * 0.22, h * 0.52),
            Radius.circular(w * 0.11),
          ),
          Paint()..color = AppColors.primary,
        );
        canvas.drawCircle(
          Offset(w * 0.65, h * 0.18),
          w * 0.10,
          Paint()..color = AppColors.cyanBright,
        );
        break;
      default:
        canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.deepNavy);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w * 0.5, h * 0.5), radius: w * 0.5),
          math.pi,
          math.pi,
          true,
          Paint()..color = AppColors.cyanBright,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w * 0.5, h * 0.5), radius: w * 0.5),
          0,
          math.pi,
          true,
          Paint()..color = AppColors.primary,
        );
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          w * 0.16,
          Paint()..color = AppColors.canvasBase,
        );
    }

    // Subtle book spine crease
    canvas.drawRect(
      Rect.fromLTWH(w * 0.10, 0, 2.2, h),
      Paint()..color = Colors.white.withValues(alpha: 0.26),
    );
  }

  @override
  bool shouldRepaint(covariant _BookCoverPainter oldDelegate) =>
      oldDelegate.variant != variant;
}

/// Deterministic geometric avatar tile for members based on NIM/memberNumber.
class MemberGeoAvatar extends StatelessWidget {
  final String name;
  final String seed;
  final double size;

  const MemberGeoAvatar({
    super.key,
    required this.name,
    required this.seed,
    this.size = 46,
  });

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  int get _variant => seed.codeUnits.fold<int>(0, (sum, c) => sum + c) % 3;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.30),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _AvatarGeoPainter(variant: _variant),
              ),
            ),
            Text(
              _initials,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.32,
                shadows: [
                  Shadow(
                    color: AppColors.deepNavy.withValues(alpha: 0.45),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarGeoPainter extends CustomPainter {
  final int variant;

  const _AvatarGeoPainter({required this.variant});

  @override
  void paint(Canvas canvas, Size size) {
    final half = size.width / 2;
    switch (variant) {
      case 0:
        canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.primary);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(half, 0), radius: half),
          0,
          math.pi / 2,
          true,
          Paint()..color = AppColors.cyanBright,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(0, size.height), radius: half),
          -math.pi / 2,
          math.pi / 2,
          true,
          Paint()..color = AppColors.deepNavy,
        );
        break;
      case 1:
        canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.deepNavy);
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: size.width),
          0,
          math.pi / 2,
          true,
          Paint()..color = AppColors.primary,
        );
        canvas.drawCircle(
          Offset(size.width * 0.80, size.height * 0.80),
          size.width * 0.28,
          Paint()..color = AppColors.cyanBright,
        );
        break;
      default:
        canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.primaryDark);
        canvas.drawRect(
          Rect.fromLTWH(0, 0, half, size.height),
          Paint()..color = AppColors.deepNavy,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(half, half), radius: half),
          0,
          math.pi / 2,
          true,
          Paint()..color = AppColors.cyanBright,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarGeoPainter oldDelegate) =>
      oldDelegate.variant != variant;
}

/// Custom flat geometric art for Empty and Error state views.
class StateGeoGraphic extends StatelessWidget {
  final bool isError;
  final double size;

  const StateGeoGraphic({
    super.key,
    this.isError = false,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _StateGeoPainter(isError: isError),
        ),
      ),
    );
  }
}

class _StateGeoPainter extends CustomPainter {
  final bool isError;

  const _StateGeoPainter({required this.isError});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (isError) {
      canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.dangerBg);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(w * 0.5, h * 0.5), radius: w * 0.36),
        math.pi,
        math.pi / 2,
        true,
        Paint()..color = AppColors.danger,
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(w * 0.5, h * 0.5), radius: w * 0.36),
        0,
        math.pi / 2,
        true,
        Paint()..color = AppColors.deepNavy,
      );
      canvas.drawCircle(
        Offset(w * 0.68, h * 0.32),
        w * 0.09,
        Paint()..color = AppColors.danger,
      );
    } else {
      canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.primarySoft);
      // Open Folio geometric book shape
      final leftPath = Path()
        ..moveTo(w * 0.5, h * 0.24)
        ..arcToPoint(
          Offset(w * 0.22, h * 0.52),
          radius: Radius.circular(w * 0.28),
          clockwise: false,
        )
        ..lineTo(w * 0.22, h * 0.80)
        ..lineTo(w * 0.5, h * 0.80)
        ..close();
      canvas.drawPath(leftPath, Paint()..color = AppColors.primary);

      final rightPath = Path()
        ..moveTo(w * 0.5, h * 0.24)
        ..arcToPoint(
          Offset(w * 0.78, h * 0.52),
          radius: Radius.circular(w * 0.28),
          clockwise: true,
        )
        ..lineTo(w * 0.78, h * 0.80)
        ..lineTo(w * 0.5, h * 0.80)
        ..close();
      canvas.drawPath(rightPath, Paint()..color = AppColors.cyanBright);

      canvas.drawCircle(
        Offset(w * 0.5, h * 0.24),
        w * 0.09,
        Paint()..color = AppColors.deepNavy,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StateGeoPainter oldDelegate) =>
      oldDelegate.isError != isError;
}
