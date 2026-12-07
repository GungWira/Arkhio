class ReminderLoanItem {
  final String bookTitle;
  final String statusLabel;
  final int fineAmount;

  const ReminderLoanItem({
    required this.bookTitle,
    required this.statusLabel,
    required this.fineAmount,
  });
}

class ReminderFormatter {
  const ReminderFormatter._();

  static String formatRupiah(int amount) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final reverseIndex = digits.length - i;
      buffer.write(digits[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }
    return '${isNegative ? '-' : ''}Rp$buffer';
  }

  /// Normalizes Indonesian WhatsApp numbers:
  /// "0812-3456-7890" -> "6281234567890"
  /// "+62 812 3456" -> "628123456"
  static String normalizeWhatsappNumber(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('0')) {
      return '62${digits.substring(1)}';
    }
    if (digits.startsWith('8')) {
      return '62$digits';
    }
    return digits;
  }

  static String buildOverdueReminder({
    required String memberName,
    required String bookTitle,
    required int overdueDays,
    required int fineAmount,
  }) {
    final formattedFine = formatRupiah(fineAmount);
    return 'Halo $memberName, pengingat dari Arkhio: buku "$bookTitle" sudah melewati jatuh tempo $overdueDays hari (denda sementara $formattedFine). Mohon segera dikembalikan ke perpustakaan ya. Terima kasih.';
  }

  static String buildMemberWhatsappReminder({
    required String memberName,
    required List<ReminderLoanItem> items,
    required int totalFine,
  }) {
    final buffer = StringBuffer()
      ..writeln('Halo $memberName,')
      ..writeln(
        'Berikut ringkasan peminjaman buku Anda di Arkhio:',
      )
      ..writeln();

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final fineText = item.fineAmount > 0
          ? ' · Denda ${formatRupiah(item.fineAmount)}'
          : '';
      buffer.writeln(
        '${i + 1}. ${item.bookTitle} (${item.statusLabel}$fineText)',
      );
    }

    buffer.writeln();
    if (totalFine > 0) {
      buffer.writeln('Total denda saat ini: ${formatRupiah(totalFine)}');
    } else {
      buffer.writeln('Total denda: Rp0');
    }
    buffer.write(
      'Mohon segera mengembalikan buku yang sudah atau mendekati jatuh tempo. Terima kasih.',
    );
    return buffer.toString();
  }
}
