import 'package:arkhio/logic/loan_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const rules = LoanRules();
  final borrowDate = DateTime(2026, 12, 1);

  group('LoanRules - Perhitungan Denda', () {
    test('Kembali di hari ke-7: denda Rp0', () {
      final returnDate = borrowDate.add(const Duration(days: 7));
      final overdueDays = rules.calculateOverdueDays(
        borrowedAt: borrowDate,
        checkDate: returnDate,
      );
      final fine = rules.calculateFine(
        borrowedAt: borrowDate,
        returnDate: returnDate,
      );

      expect(overdueDays, 0);
      expect(fine, 0);
    });

    test('Kembali di hari ke-10: terlambat 3 hari, denda Rp3.000', () {
      final returnDate = borrowDate.add(const Duration(days: 10));
      final overdueDays = rules.calculateOverdueDays(
        borrowedAt: borrowDate,
        checkDate: returnDate,
      );
      final fine = rules.calculateFine(
        borrowedAt: borrowDate,
        returnDate: returnDate,
      );

      expect(overdueDays, 3);
      expect(fine, 3000);
    });

    test('Terlambat 30 hari: denda maksimal Rp20.000', () {
      // Pinjam 7 hari + terlambat 30 hari = kembali di hari ke-37
      final returnDate = borrowDate.add(const Duration(days: 37));
      final overdueDays = rules.calculateOverdueDays(
        borrowedAt: borrowDate,
        checkDate: returnDate,
      );
      final fine = rules.calculateFine(
        borrowedAt: borrowDate,
        returnDate: returnDate,
      );

      expect(overdueDays, 30);
      expect(fine, 20000);
    });

    test('Kembali lebih awal (hari ke-3): denda Rp0', () {
      final returnDate = borrowDate.add(const Duration(days: 3));
      final fine = rules.calculateFine(
        borrowedAt: borrowDate,
        returnDate: returnDate,
      );

      expect(fine, 0);
    });

    test('Batas tepat denda maksimal: terlambat 20 hari dan 21 hari tetap Rp20.000', () {
      final day20Late = borrowDate.add(const Duration(days: 27));
      final day21Late = borrowDate.add(const Duration(days: 28));

      expect(
        rules.calculateFine(borrowedAt: borrowDate, returnDate: day20Late),
        20000,
      );
      expect(
        rules.calculateFine(borrowedAt: borrowDate, returnDate: day21Late),
        20000,
      );
    });
  });

  group('LoanRules - Validasi Kelayakan Peminjaman', () {
    test('Anggota sudah meminjam 3 buku: pinjaman keempat ditolak', () {
      final result = rules.checkBorrowEligibility(
        activeLoansCount: 3,
        unpaidFine: 0,
        availableCopies: 2,
        memberName: 'Budi',
      );

      expect(result.allowed, isFalse);
      expect(result.error, LoanEligibilityError.maxLoansReached);
      expect(result.message, contains('3 buku'));
    });

    test('Anggota masih punya denda belum lunas: pinjaman ditolak', () {
      final result = rules.checkBorrowEligibility(
        activeLoansCount: 1,
        unpaidFine: 3000,
        availableCopies: 2,
        memberName: 'Budi',
      );

      expect(result.allowed, isFalse);
      expect(result.error, LoanEligibilityError.hasUnpaidFine);
      expect(result.message, contains('Rp3.000'));
    });

    test('Semua eksemplar buku sedang dipinjam: pinjaman ditolak', () {
      final result = rules.checkBorrowEligibility(
        activeLoansCount: 0,
        unpaidFine: 0,
        availableCopies: 0,
        memberName: 'Sinta',
      );

      expect(result.allowed, isFalse);
      expect(result.error, LoanEligibilityError.bookUnavailable);
    });

    test('Semua syarat terpenuhi: pinjaman diizinkan', () {
      final result = rules.checkBorrowEligibility(
        activeLoansCount: 2,
        unpaidFine: 0,
        availableCopies: 1,
        memberName: 'Sinta',
      );

      expect(result.allowed, isTrue);
      expect(result.error, isNull);
    });
  });
}
