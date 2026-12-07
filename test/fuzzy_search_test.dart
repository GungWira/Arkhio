import 'package:arkhio/logic/fuzzy_search.dart';
import 'package:arkhio/logic/reminder_formatter.dart';
import 'package:arkhio/logic/text_case_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FuzzySearch', () {
    test('Tetap menemukan buku meski ada typo 1-2 huruf', () {
      final books = [
        'Algoritma & Pemrograman Dasar',
        'Clean Code',
        'Basis Data Relasional',
      ];

      final results = FuzzySearch.filterAndRank(books, 'algortima', (b) => b);
      expect(results, contains('Algoritma & Pemrograman Dasar'));
    });

    test('Kecocokan eksak muncul lebih atas daripada kecocokan typo', () {
      final books = [
        'Fluter Dasar untuk Pemula',
        'Flutter Apprentice',
      ];

      final results = FuzzySearch.filterAndRank(books, 'flutter', (b) => b);
      expect(results.first, 'Flutter Apprentice');
    });

    test('Kata kunci tidak relevan mengembalikan daftar kosong', () {
      final books = ['Pemrograman Dart', 'Jaringan Komputer'];

      final results = FuzzySearch.filterAndRank(books, 'biologi', (b) => b);
      expect(results, isEmpty);
    });
  });

  group('ReminderFormatter', () {
    test('Format Rupiah dan pesan pengingat keterlambatan benar', () {
      expect(ReminderFormatter.formatRupiah(3000), 'Rp3.000');
      expect(ReminderFormatter.formatRupiah(20000), 'Rp20.000');

      final message = ReminderFormatter.buildOverdueReminder(
        memberName: 'Budi',
        bookTitle: 'Clean Code',
        overdueDays: 3,
        fineAmount: 3000,
      );
      expect(message, contains('Budi'));
      expect(message, contains('Clean Code'));
      expect(message, contains('3 hari'));
      expect(message, contains('Rp3.000'));
    });

    test('Normalisasi nomor WA dan template daftar buku pinjaman benar', () {
      expect(
        ReminderFormatter.normalizeWhatsappNumber('0812-3456-7890'),
        '6281234567890',
      );
      expect(
        ReminderFormatter.normalizeWhatsappNumber('+62 813 9988 7766'),
        '6281399887766',
      );

      final waMsg = ReminderFormatter.buildMemberWhatsappReminder(
        memberName: 'Budi',
        items: const [
          ReminderLoanItem(
            bookTitle: 'Clean Code',
            statusLabel: 'Terlambat 3 hari',
            fineAmount: 3000,
          ),
          ReminderLoanItem(
            bookTitle: 'Flutter Apprentice',
            statusLabel: 'Aktif, sisa 4 hari',
            fineAmount: 0,
          ),
        ],
        totalFine: 3000,
      );
      expect(waMsg, contains('1. Clean Code'));
      expect(waMsg, contains('2. Flutter Apprentice'));
      expect(waMsg, contains('Total denda saat ini: Rp3.000'));
    });
  });

  group('TextCaseFormatter (Kombinasi Hasil Scan OCR)', () {
    test('Menggabungkan beberapa kata berurutan dipisah spasi dengan 3 format huruf', () {
      final segments = ['ATOMIC', 'habits'];

      expect(
        TextCaseFormatter.combineAndFormat(
          segments,
          mode: TextCaseMode.lowercase,
        ),
        'atomic habits',
      );
      expect(
        TextCaseFormatter.combineAndFormat(
          segments,
          mode: TextCaseMode.uppercase,
        ),
        'ATOMIC HABITS',
      );
      expect(
        TextCaseFormatter.combineAndFormat(
          segments,
          mode: TextCaseMode.titleCase,
        ),
        'Atomic Habits',
      );
    });
  });
}
