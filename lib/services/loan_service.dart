import '../logic/loan_rules.dart';
import '../models/loan.dart';
import 'book_service.dart';
import 'database_helper.dart';
import 'member_service.dart';

class ReturnBookResult {
  final int overdueDays;
  final int fineAmount;
  final bool finePaid;

  const ReturnBookResult({
    required this.overdueDays,
    required this.fineAmount,
    required this.finePaid,
  });
}

class LoanService {
  final DatabaseHelper _dbHelper;
  final BookService _bookService;
  final MemberService _memberService;
  final LoanRules _rules;

  LoanService({
    DatabaseHelper? dbHelper,
    BookService? bookService,
    MemberService? memberService,
    LoanRules? rules,
  })  : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _bookService = bookService ?? BookService(dbHelper: dbHelper),
        _memberService = memberService ?? MemberService(dbHelper: dbHelper),
        _rules = rules ?? const LoanRules();

  Future<List<LoanDetail>> getAllLoanDetails() async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT l.*,
        b.title AS book_title,
        b.author AS book_author,
        b.isbn AS book_isbn,
        b.cover_path AS book_cover_path,
        m.name AS member_name,
        m.member_number AS member_number,
        m.whatsapp AS member_whatsapp
      FROM loans l
      INNER JOIN books b ON b.id = l.book_id
      INNER JOIN members m ON m.id = l.member_id
      ORDER BY l.returned_at IS NOT NULL ASC, l.due_date ASC, l.id DESC
    ''');

    return rows.map(LoanDetail.fromJoinedMap).toList();
  }

  Future<List<LoanDetail>> getLoansByMember(int memberId) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT l.*,
        b.title AS book_title,
        b.author AS book_author,
        b.isbn AS book_isbn,
        b.cover_path AS book_cover_path,
        m.name AS member_name,
        m.member_number AS member_number,
        m.whatsapp AS member_whatsapp
      FROM loans l
      INNER JOIN books b ON b.id = l.book_id
      INNER JOIN members m ON m.id = l.member_id
      WHERE l.member_id = ?
      ORDER BY l.returned_at IS NOT NULL ASC, l.borrowed_at DESC
    ''', [memberId]);

    return rows.map(LoanDetail.fromJoinedMap).toList();
  }

  Future<List<LoanDetail>> getLoansByBook(int bookId) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT l.*,
        b.title AS book_title,
        b.author AS book_author,
        b.isbn AS book_isbn,
        b.cover_path AS book_cover_path,
        m.name AS member_name,
        m.member_number AS member_number,
        m.whatsapp AS member_whatsapp
      FROM loans l
      INNER JOIN books b ON b.id = l.book_id
      INNER JOIN members m ON m.id = l.member_id
      WHERE l.book_id = ?
      ORDER BY l.returned_at IS NOT NULL ASC, l.borrowed_at DESC
    ''', [bookId]);

    return rows.map(LoanDetail.fromJoinedMap).toList();
  }

  Future<int> borrowBook({
    required int bookId,
    required int memberId,
    DateTime? borrowedAt,
  }) async {
    final bookInfo = await _bookService.getBookWithAvailability(bookId);
    if (bookInfo == null) {
      throw const AppException('Buku yang dipilih tidak ditemukan.');
    }

    final memberInfo = await _memberService.getMemberSummary(memberId);
    if (memberInfo == null) {
      throw const AppException('Anggota yang dipilih tidak ditemukan.');
    }

    final eligibility = _rules.checkBorrowEligibility(
      activeLoansCount: memberInfo.activeLoansCount,
      unpaidFine: memberInfo.unpaidFine,
      availableCopies: bookInfo.availableCopies,
      memberName: memberInfo.member.name,
    );

    if (!eligibility.allowed) {
      throw AppException(eligibility.message ?? 'Peminjaman tidak diizinkan.');
    }

    final now = borrowedAt ?? DateTime.now();
    final startDate = DateTime(now.year, now.month, now.day);
    final dueDate = _rules.calculateDueDate(startDate);

    final loan = Loan(
      bookId: bookId,
      memberId: memberId,
      borrowedAt: startDate,
      dueDate: dueDate,
      fineAmount: 0,
      finePaid: true,
    );

    final db = await _dbHelper.database;
    return db.insert('loans', loan.toMap());
  }

  Future<ReturnBookResult> returnBook({
    required int loanId,
    DateTime? returnDate,
    bool payFineImmediately = false,
  }) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'loans',
      where: 'id = ?',
      whereArgs: [loanId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppException('Data pinjaman tidak ditemukan.');
    }

    final loan = Loan.fromMap(rows.first);
    if (loan.isReturned) {
      throw const AppException('Buku ini sudah dikembalikan sebelumnya.');
    }

    final actualReturn = returnDate ?? DateTime.now();
    final returnDay = DateTime(
      actualReturn.year,
      actualReturn.month,
      actualReturn.day,
    );

    final overdueDays = _rules.calculateOverdueDays(
      borrowedAt: loan.borrowedAt,
      checkDate: returnDay,
    );
    final fineAmount = _rules.calculateFine(
      borrowedAt: loan.borrowedAt,
      returnDate: returnDay,
    );
    final finePaid = fineAmount == 0 || payFineImmediately;

    await db.update(
      'loans',
      {
        'returned_at': returnDay.toIso8601String(),
        'fine_amount': fineAmount,
        'fine_paid': finePaid ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [loanId],
    );

    return ReturnBookResult(
      overdueDays: overdueDays,
      fineAmount: fineAmount,
      finePaid: finePaid,
    );
  }

  Future<void> markFinePaid(int loanId) async {
    final db = await _dbHelper.database;
    await db.update(
      'loans',
      {'fine_paid': 1},
      where: 'id = ?',
      whereArgs: [loanId],
    );
  }

  Future<void> markAllMemberFinesPaid(int memberId) async {
    final db = await _dbHelper.database;
    await db.update(
      'loans',
      {'fine_paid': 1},
      where: 'member_id = ? AND fine_paid = 0',
      whereArgs: [memberId],
    );
  }
}
