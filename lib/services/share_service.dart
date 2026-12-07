import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../logic/loan_rules.dart';
import '../logic/reminder_formatter.dart';
import '../models/loan.dart';

class ShareService {
  const ShareService._();

  static Future<void> shareOverdueReminder({
    required String memberName,
    required String bookTitle,
    required int overdueDays,
    required int fineAmount,
  }) async {
    final message = ReminderFormatter.buildOverdueReminder(
      memberName: memberName,
      bookTitle: bookTitle,
      overdueDays: overdueDays,
      fineAmount: fineAmount,
    );

    await SharePlus.instance.share(
      ShareParams(
        text: message,
        subject: 'Pengingat Pengembalian Buku - Arkhio',
      ),
    );
  }

  /// Sends a full WhatsApp reminder listing all active/unpaid books for a member.
  /// Opens WhatsApp directly if [whatsappNumber] is set, otherwise falls back to system Share.
  static Future<void> sendMemberWhatsappReminder({
    required String memberName,
    required String? whatsappNumber,
    required List<LoanDetail> memberLoans,
    required LoanRules rules,
  }) async {
    final now = DateTime.now();
    final relevantLoans = memberLoans
        .where((l) => !l.loan.isReturned || (l.loan.fineAmount > 0 && !l.loan.finePaid))
        .toList();

    final items = <ReminderLoanItem>[];
    var totalFine = 0;

    for (final detail in relevantLoans) {
      if (detail.loan.isReturned) {
        totalFine += detail.loan.fineAmount;
        items.add(
          ReminderLoanItem(
            bookTitle: detail.bookTitle,
            statusLabel: 'Dikembalikan, denda belum lunas',
            fineAmount: detail.loan.fineAmount,
          ),
        );
      } else {
        final overdue = rules.calculateOverdueDays(
          borrowedAt: detail.loan.borrowedAt,
          checkDate: now,
        );
        final remaining = rules.calculateRemainingDays(
          dueDate: detail.loan.dueDate,
          checkDate: now,
        );
        final fine = rules.calculateFine(
          borrowedAt: detail.loan.borrowedAt,
          returnDate: now,
        );
        totalFine += fine;

        final status = overdue > 0
            ? 'Terlambat $overdue hari'
            : remaining == 0
                ? 'Jatuh tempo hari ini'
                : 'Aktif, sisa $remaining hari';

        items.add(
          ReminderLoanItem(
            bookTitle: detail.bookTitle,
            statusLabel: status,
            fineAmount: fine,
          ),
        );
      }
    }

    final message = ReminderFormatter.buildMemberWhatsappReminder(
      memberName: memberName,
      items: items,
      totalFine: totalFine,
    );

    final normalized = ReminderFormatter.normalizeWhatsappNumber(
      whatsappNumber ?? '',
    );

    if (normalized.isNotEmpty) {
      final waUri = Uri.parse(
        'https://wa.me/$normalized?text=${Uri.encodeComponent(message)}',
      );
      final launched = await launchUrl(
        waUri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) return;
    }

    await SharePlus.instance.share(
      ShareParams(
        text: message,
        subject: 'Pengingat Peminjaman Buku - Arkhio',
      ),
    );
  }
}
