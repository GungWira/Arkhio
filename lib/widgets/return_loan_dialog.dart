import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../logic/reminder_formatter.dart';
import '../models/loan.dart';
import '../providers/library_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

Future<void> showReturnLoanDialog({
  required BuildContext context,
  required WidgetRef ref,
  required LoanDetail detail,
}) async {
  final rules = ref.read(loanRulesProvider);
  final now = DateTime.now();
  final overdueDays = rules.calculateOverdueDays(
    borrowedAt: detail.loan.borrowedAt,
    checkDate: now,
  );
  final fineAmount = rules.calculateFine(
    borrowedAt: detail.loan.borrowedAt,
    returnDate: now,
  );

  var payNow = fineAmount > 0;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text('Kembalikan buku?', style: AppTypography.sectionTitle()),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(detail.bookTitle, style: AppTypography.cardTitle()),
                const SizedBox(height: 2),
                Text(
                  'Peminjam: ${detail.memberName} (${detail.memberNumber})',
                  style: AppTypography.caption(),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: fineAmount > 0
                        ? AppColors.dangerBg
                        : AppColors.successBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fineAmount > 0
                            ? 'Terlambat $overdueDays hari'
                            : 'Dikembalikan tepat waktu',
                        style: AppTypography.caption(
                          color: fineAmount > 0
                              ? AppColors.danger
                              : AppColors.success,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Total denda: ${ReminderFormatter.formatRupiah(fineAmount)}',
                        style: AppTypography.monoData(
                          color: fineAmount > 0
                              ? AppColors.danger
                              : AppColors.success,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (fineAmount > 0) ...[
                  const SizedBox(height: 10),
                  CheckboxListTile(
                    value: payNow,
                    onChanged: (val) => setState(() => payNow = val ?? false),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppColors.primary,
                    title: Text(
                      'Tandai denda sudah dibayar lunas',
                      style: AppTypography.body(color: AppColors.inkPrimary),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Konfirmasi'),
              ),
            ],
          );
        },
      );
    },
  );

  if (confirmed != true || !context.mounted) return;

  try {
    final result = await ref.read(libraryActionsProvider).returnBook(
          loanId: detail.loan.id!,
          bookId: detail.loan.bookId,
          memberId: detail.loan.memberId,
          payFineImmediately: payNow,
        );
    if (!context.mounted) return;
    final msg = result.fineAmount == 0
        ? 'Buku dikembalikan tepat waktu (denda Rp0).'
        : result.finePaid
            ? 'Buku dikembalikan. Denda ${ReminderFormatter.formatRupiah(result.fineAmount)} sudah lunas.'
            : 'Buku dikembalikan. Denda ${ReminderFormatter.formatRupiah(result.fineAmount)} tercatat belum lunas.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.toString())),
    );
  }
}
