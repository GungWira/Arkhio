import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum BadgeTone { success, warning, danger, info }

class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeTone tone;
  final bool showDot;

  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.showDot = true,
  });

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      BadgeTone.success => (AppColors.success, AppColors.successBg),
      BadgeTone.warning => (AppColors.warning, AppColors.warningBg),
      BadgeTone.danger => (AppColors.danger, AppColors.dangerBg),
      BadgeTone.info => (AppColors.primary, AppColors.primarySoft),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: fg,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: AppTypography.caption(color: fg).copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
