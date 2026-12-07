import 'reminder_formatter.dart';

class LoanPolicy {
  final int maxActiveLoans;
  final int loanDurationDays;
  final int finePerDay;
  final int maxFinePerBook;

  const LoanPolicy({
    this.maxActiveLoans = 3,
    this.loanDurationDays = 7,
    this.finePerDay = 1000,
    this.maxFinePerBook = 20000,
  });
}

enum LoanEligibilityError {
  maxLoansReached,
  hasUnpaidFine,
  bookUnavailable,
}

class LoanEligibilityResult {
  final bool allowed;
  final LoanEligibilityError? error;
  final String? message;

  const LoanEligibilityResult.allow()
      : allowed = true,
        error = null,
        message = null;

  const LoanEligibilityResult.deny({
    required this.error,
    required this.message,
  }) : allowed = false;
}

class LoanRules {
  final LoanPolicy policy;

  const LoanRules({this.policy = const LoanPolicy()});

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  DateTime calculateDueDate(DateTime borrowedAt) {
    final start = _dateOnly(borrowedAt);
    return start.add(Duration(days: policy.loanDurationDays));
  }

  int calculateOverdueDays({
    required DateTime borrowedAt,
    required DateTime checkDate,
  }) {
    final due = calculateDueDate(borrowedAt);
    final current = _dateOnly(checkDate);
    final diff = current.difference(due).inDays;
    return diff > 0 ? diff : 0;
  }

  int calculateFine({
    required DateTime borrowedAt,
    required DateTime returnDate,
  }) {
    final overdueDays = calculateOverdueDays(
      borrowedAt: borrowedAt,
      checkDate: returnDate,
    );
    if (overdueDays <= 0) return 0;

    final rawFine = overdueDays * policy.finePerDay;
    return rawFine > policy.maxFinePerBook ? policy.maxFinePerBook : rawFine;
  }

  int calculateRemainingDays({
    required DateTime dueDate,
    required DateTime checkDate,
  }) {
    final due = _dateOnly(dueDate);
    final current = _dateOnly(checkDate);
    return due.difference(current).inDays;
  }

  LoanEligibilityResult checkBorrowEligibility({
    required int activeLoansCount,
    required int unpaidFine,
    required int availableCopies,
    String? memberName,
  }) {
    final actor = (memberName != null && memberName.trim().isNotEmpty)
        ? memberName.trim()
        : 'Anggota ini';

    if (unpaidFine > 0) {
      return LoanEligibilityResult.deny(
        error: LoanEligibilityError.hasUnpaidFine,
        message:
            '$actor masih punya denda ${ReminderFormatter.formatRupiah(unpaidFine)} belum lunas. Lunasi dulu sebelum meminjam.',
      );
    }

    if (activeLoansCount >= policy.maxActiveLoans) {
      return LoanEligibilityResult.deny(
        error: LoanEligibilityError.maxLoansReached,
        message:
            '$actor sudah meminjam ${policy.maxActiveLoans} buku aktif. Kembalikan 1 buku dulu sebelum meminjam lagi.',
      );
    }

    if (availableCopies <= 0) {
      return const LoanEligibilityResult.deny(
        error: LoanEligibilityError.bookUnavailable,
        message: 'Semua eksemplar buku ini sedang dipinjam (0 tersedia).',
      );
    }

    return const LoanEligibilityResult.allow();
  }

  static String normalizeIsbn(String raw) {
    return raw.replaceAll(RegExp(r'[^0-9Xx]'), '').toUpperCase();
  }

  static bool isValidIsbn(String raw) {
    final cleaned = normalizeIsbn(raw);
    if (cleaned.length == 13) {
      return RegExp(r'^\d{13}$').hasMatch(cleaned);
    }
    if (cleaned.length == 10) {
      return RegExp(r'^\d{9}[\dX]$').hasMatch(cleaned);
    }
    return false;
  }
}
