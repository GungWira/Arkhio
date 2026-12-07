class Book {
  final int? id;
  final String title;
  final String author;
  final String isbn;
  final int totalCopies;
  final String? coverPath;
  final DateTime createdAt;

  const Book({
    this.id,
    required this.title,
    required this.author,
    required this.isbn,
    required this.totalCopies,
    this.coverPath,
    required this.createdAt,
  });

  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      id: map['id'] as int?,
      title: map['title'] as String,
      author: map['author'] as String,
      isbn: map['isbn'] as String,
      totalCopies: map['total_copies'] as int,
      coverPath: map['cover_path'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'author': author,
      'isbn': isbn,
      'total_copies': totalCopies,
      'cover_path': coverPath,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Book copyWith({
    int? id,
    String? title,
    String? author,
    String? isbn,
    int? totalCopies,
    String? coverPath,
    bool clearCoverPath = false,
    DateTime? createdAt,
  }) {
    return Book(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      isbn: isbn ?? this.isbn,
      totalCopies: totalCopies ?? this.totalCopies,
      coverPath: clearCoverPath ? null : (coverPath ?? this.coverPath),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class BookWithAvailability {
  final Book book;
  final int activeLoansCount;

  const BookWithAvailability({
    required this.book,
    required this.activeLoansCount,
  });

  int get availableCopies {
    final available = book.totalCopies - activeLoansCount;
    return available < 0 ? 0 : available;
  }

  bool get isAvailable => availableCopies > 0;
}
