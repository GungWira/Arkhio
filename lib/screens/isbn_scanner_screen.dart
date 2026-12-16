import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../logic/loan_rules.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class IsbnScannerScreen extends StatefulWidget {
  const IsbnScannerScreen({super.key});

  @override
  State<IsbnScannerScreen> createState() => _IsbnScannerScreenState();
}

class _IsbnScannerScreenState extends State<IsbnScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.code128,
    ],
    detectionSpeed: DetectionSpeed.normal,
  );
  bool _hasScanned = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_hasScanned || capture.barcodes.isEmpty) return;

    // Prioritize ISBN-13 (starts with 978 or 979) if multiple barcodes appear inside window.
    String? bestCode;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.trim().isEmpty) continue;
      final cleaned = LoanRules.normalizeIsbn(raw);
      if (cleaned.length == 13 &&
          (cleaned.startsWith('978') || cleaned.startsWith('979'))) {
        bestCode = cleaned;
        break;
      }
      bestCode ??= cleaned.isNotEmpty ? cleaned : raw.trim();
    }

    if (bestCode != null && mounted) {
      _hasScanned = true;
      context.pop(bestCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepNavy,
      appBar: AppBar(
        title: const Text(
          'Scan Barcode ISBN',
          style: TextStyle(color: Colors.white),
        ),
        foregroundColor: Colors.white,
        backgroundColor: AppColors.deepNavy,
        actions: [
          IconButton(
            tooltip: 'Nyalakan Lampu',
            icon: const Icon(LucideIcons.flashlight, size: 20),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          final boxWidth = (width * 0.78).clamp(220.0, 300.0);
          const boxHeight = 132.0;

          final scanRect = Rect.fromCenter(
            center: Offset(width / 2, height * 0.44),
            width: boxWidth,
            height: boxHeight,
          );

          return Stack(
            children: [
              MobileScanner(
                controller: _controller,
                scanWindow: scanRect,
                onDetect: _onDetect,
                errorBuilder: (context, error) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            LucideIcons.cameraOff,
                            color: AppColors.cyanBright,
                            size: 44,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Kamera tidak dapat diakses',
                            style: AppTypography.sectionTitle(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Aktifkan izin kamera di pengaturan perangkat, atau kembali untuk mengetik ISBN secara manual.',
                            textAlign: TextAlign.center,
                            style: AppTypography.body(
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: () => context.pop(),
                            child: const Text('Input Manual'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // Dimmed mask outside exact scanWindow so only the inside area is active
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ScanOverlayPainter(scanRect: scanRect),
                  ),
                ),
              ),

              Positioned(
                left: 24,
                right: 24,
                bottom: 36,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.deepNavy.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Text(
                    'Posisikan barcode ISBN tepat di dalam kotak. Area di luar kotak tidak akan terbaca.',
                    textAlign: TextAlign.center,
                    style: AppTypography.caption(color: Colors.white),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ScanOverlayPainter extends CustomPainter {
  final Rect scanRect;

  const _ScanOverlayPainter({required this.scanRect});

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final holePath = Path()
      ..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(16)));
    final maskPath = Path.combine(PathOperation.difference, fullPath, holePath);

    canvas.drawPath(
      maskPath,
      Paint()..color = AppColors.deepNavy.withValues(alpha: 0.62),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(scanRect, const Radius.circular(16)),
      Paint()
        ..color = AppColors.cyanBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Center laser guide line
    canvas.drawLine(
      Offset(scanRect.left + 14, scanRect.center.dy),
      Offset(scanRect.right - 14, scanRect.center.dy),
      Paint()
        ..color = AppColors.cyanBright.withValues(alpha: 0.75)
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _ScanOverlayPainter oldDelegate) =>
      oldDelegate.scanRect != scanRect;
}
