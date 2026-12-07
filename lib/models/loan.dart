class Loan {
  final int? id;
  final int bookId;
  final int memberId;
  final DateTime borrowedAt;
  final DateTime dueDate;
  final DateTime? returnedAt;
  final int fineAmount;
  final bool finePaid;

  const Loan({
    this.id,
    required this.bookId,
    required this.memberId,
    required this.borrowedAt,
    required this.dueDate,
    this.returnedAt,
    this.fineAmount = 0,
    this.finePaid = true,
  });

  bool get isReturned => returnedAt != null;

  factory Loan.fromMap(Map<String, dynamic> map) {
    return Loan(
      id: map['id'] as int?,
      bookId: map['book_id'] as int,
      memberId: map['member_id'] as int,
      borrowedAt: DateTime.parse(map['borrowed_at'] as String),
      dueDate: DateTime.parse(map['due_date'] as String),
      returnedAt: map['returned_at'] != null
          ? DateTime.parse(map['returned_at'] as String)
          : null,
      fineAmount: (map['fine_amount'] as int?) ?? 0,
      finePaid: ((map['fine_paid'] as int?) ?? 1) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'book_id': bookId,
      'member_id': memberId,
      'borrowed_at': borrowedAt.toIso8601String(),
      'due_date': dueDate.toIso8601String(),
      'returned_at': returnedAt?.toIso8601String(),
      'fine_amount': fineAmount,
      'fine_paid': finePaid ? 1 : 0,
    };
  }

  Loan copyWith({
    int? id,
    int? bookId,
    int? memberId,
    DateTime? borrowedAt,
    DateTime? dueDate,
    DateTime? returnedAt,
    int? fineAmount,
    bool? finePaid,
  }) {
    return Loan(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      memberId: memberId ?? this.memberId,
      borrowedAt: borrowedAt ?? this.borrowedAt,
      dueDate: dueDate ?? this.dueDate,
      returnedAt: returnedAt ?? this.returnedAt,
      fineAmount: fineAmount ?? this.fineAmount,
      finePaid: finePaid ?? this.finePaid,
    );
  }
}

class LoanDetail {
  final Loan loan;
  final String bookTitle;
  final String bookAuthor;
  final String bookIsbn;
  final String? bookCoverPath;
  final String memberName;
  final String memberNumber;
  final String? memberWhatsapp;

  const LoanDetail({
    required this.loan,
    required this.bookTitle,
    required this.bookAuthor,
    required this.bookIsbn,
    this.bookCoverPath,
    required this.memberName,
    required this.memberNumber,
    this.memberWhatsapp,
  });

  factory LoanDetail.fromJoinedMap(Map<String, dynamic> map) {
    return LoanDetail(
      loan: Loan.fromMap(map),
      bookTitle: map['book_title'] as String,
      bookAuthor: map['book_author'] as String,
      bookIsbn: map['book_isbn'] as String,
      bookCoverPath: map['book_cover_path'] as String?,
      memberName: map['member_name'] as String,
      memberNumber: map['member_number'] as String,
      memberWhatsapp: map['member_whatsapp'] as String?,
    );
  }
}
