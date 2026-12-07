import 'package:sqflite/sqflite.dart';

import '../logic/loan_rules.dart';
import '../models/book.dart';
import 'database_helper.dart';

class BookService {
  final DatabaseHelper _dbHelper;

  BookService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<BookWithAvailability>> getAllBooksWithAvailability() async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT b.*,
        (SELECT COUNT(*) FROM loans l WHERE l.book_id = b.id AND l.returned_at IS NULL) AS active_loans_count
      FROM books b
      ORDER BY b.created_at DESC, b.id DESC
    ''');

    return rows
        .map(
          (row) => BookWithAvailability(
            book: Book.fromMap(row),
            activeLoansCount: (row['active_loans_count'] as int?) ?? 0,
          ),
        )
        .toList();
  }

  Future<BookWithAvailability?> getBookWithAvailability(int id) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT b.*,
        (SELECT COUNT(*) FROM loans l WHERE l.book_id = b.id AND l.returned_at IS NULL) AS active_loans_count
      FROM books b
      WHERE b.id = ?
      LIMIT 1
    ''', [id]);

    if (rows.isEmpty) return null;
    final row = rows.first;
    return BookWithAvailability(
      book: Book.fromMap(row),
      activeLoansCount: (row['active_loans_count'] as int?) ?? 0,
    );
  }

  Future<BookWithAvailability?> findByIsbn(String rawIsbn) async {
    final normalized = LoanRules.normalizeIsbn(rawIsbn);
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT b.*,
        (SELECT COUNT(*) FROM loans l WHERE l.book_id = b.id AND l.returned_at IS NULL) AS active_loans_count
      FROM books b
      WHERE b.isbn = ?
      LIMIT 1
    ''', [normalized]);

    if (rows.isEmpty) return null;
    final row = rows.first;
    return BookWithAvailability(
      book: Book.fromMap(row),
      activeLoansCount: (row['active_loans_count'] as int?) ?? 0,
    );
  }

  Future<int> insertBook(Book book) async {
    final db = await _dbHelper.database;
    final normalizedBook = book.copyWith(
      title: book.title.trim(),
      author: book.author.trim(),
      isbn: LoanRules.normalizeIsbn(book.isbn),
    );

    try {
      return await db.insert('books', normalizedBook.toMap());
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const AppException(
          'ISBN ini sudah terdaftar di katalog. Gunakan buku yang ada atau tambah jumlah eksemplarnya.',
        );
      }
      rethrow;
    }
  }

  Future<void> updateBook(Book book) async {
    if (book.id == null) {
      throw const AppException('ID buku tidak valid.');
    }
    final current = await getBookWithAvailability(book.id!);
    if (current == null) {
      throw const AppException('Buku tidak ditemukan.');
    }
    if (book.totalCopies < current.activeLoansCount) {
      throw AppException(
        'Jumlah eksemplar tidak boleh kurang dari ${current.activeLoansCount} karena sedang dipinjam.',
      );
    }

    final db = await _dbHelper.database;
    final normalizedBook = book.copyWith(
      title: book.title.trim(),
      author: book.author.trim(),
      isbn: LoanRules.normalizeIsbn(book.isbn),
    );

    try {
      await db.update(
        'books',
        normalizedBook.toMap(),
        where: 'id = ?',
        whereArgs: [book.id],
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const AppException('ISBN sudah dipakai oleh buku lain.');
      }
      rethrow;
    }
  }

  Future<void> deleteBook(int id) async {
    final current = await getBookWithAvailability(id);
    if (current == null) return;
    if (current.activeLoansCount > 0) {
      throw AppException(
        'Buku ini masih dipinjam (${current.activeLoansCount} eksemplar aktif). Kembalikan dulu sebelum menghapus.',
      );
    }

    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete('loans', where: 'book_id = ?', whereArgs: [id]);
      await txn.delete('books', where: 'id = ?', whereArgs: [id]);
    });
  }
}
