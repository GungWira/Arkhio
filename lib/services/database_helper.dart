import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

class DatabaseHelper {
  final String? _customPath;
  Database? _localDb;

  DatabaseHelper._({String? customPath}) : _customPath = customPath;

  factory DatabaseHelper.forTesting(String path) {
    return DatabaseHelper._(customPath: path);
  }

  static final DatabaseHelper instance = DatabaseHelper._();

  Future<Database> get database async {
    if (_localDb != null) return _localDb!;
    _localDb = await _initDatabase();
    return _localDb!;
  }

  Future<void> close() async {
    await _localDb?.close();
    _localDb = null;
  }

  Future<Database> _initDatabase() async {
    final fullPath = _customPath ?? p.join(await getDatabasesPath(), 'arkhio.db');

    return openDatabase(
      fullPath,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE books ADD COLUMN cover_path TEXT');
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE members ADD COLUMN whatsapp TEXT');
          await db.execute('ALTER TABLE members ADD COLUMN ktm_photo_path TEXT');
        }
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE books (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            author TEXT NOT NULL,
            isbn TEXT NOT NULL UNIQUE,
            total_copies INTEGER NOT NULL,
            cover_path TEXT,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE members (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            member_number TEXT NOT NULL UNIQUE,
            whatsapp TEXT,
            ktm_photo_path TEXT,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE loans (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            book_id INTEGER NOT NULL,
            member_id INTEGER NOT NULL,
            borrowed_at TEXT NOT NULL,
            due_date TEXT NOT NULL,
            returned_at TEXT,
            fine_amount INTEGER NOT NULL DEFAULT 0,
            fine_paid INTEGER NOT NULL DEFAULT 1,
            FOREIGN KEY (book_id) REFERENCES books (id) ON DELETE RESTRICT,
            FOREIGN KEY (member_id) REFERENCES members (id) ON DELETE RESTRICT
          )
        ''');

        await _seedInitialData(db);
      },
    );
  }

  Future<void> _seedInitialData(Database db) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final book1 = await db.insert('books', {
      'title': 'Algoritma & Pemrograman',
      'author': 'Rinaldi Munir',
      'isbn': '9786021514912',
      'total_copies': 4,
      'created_at': today.subtract(const Duration(days: 40)).toIso8601String(),
    });
    final book2 = await db.insert('books', {
      'title': 'Clean Code',
      'author': 'Robert C. Martin',
      'isbn': '9780132350884',
      'total_copies': 2,
      'created_at': today.subtract(const Duration(days: 35)).toIso8601String(),
    });
    final book3 = await db.insert('books', {
      'title': 'Flutter Apprentice',
      'author': 'Kodeco Team',
      'isbn': '9781950325719',
      'total_copies': 3,
      'created_at': today.subtract(const Duration(days: 30)).toIso8601String(),
    });
    final book4 = await db.insert('books', {
      'title': 'Basis Data Relasional',
      'author': 'Fathansyah',
      'isbn': '9786026232113',
      'total_copies': 2,
      'created_at': today.subtract(const Duration(days: 25)).toIso8601String(),
    });
    await db.insert('books', {
      'title': 'Jaringan Komputer Dasar',
      'author': 'Andrew S. Tanenbaum',
      'isbn': '9780132126953',
      'total_copies': 2,
      'created_at': today.subtract(const Duration(days: 20)).toIso8601String(),
    });

    final member1 = await db.insert('members', {
      'name': 'Budi Santoso',
      'member_number': '230101045',
      'whatsapp': '6281234567801',
      'created_at': today.subtract(const Duration(days: 40)).toIso8601String(),
    });
    final member2 = await db.insert('members', {
      'name': 'Sinta Dewi',
      'member_number': '230101018',
      'whatsapp': '6281234567802',
      'created_at': today.subtract(const Duration(days: 38)).toIso8601String(),
    });
    final member3 = await db.insert('members', {
      'name': 'Made Putra',
      'member_number': '230101022',
      'whatsapp': '6281234567803',
      'created_at': today.subtract(const Duration(days: 35)).toIso8601String(),
    });
    await db.insert('members', {
      'name': 'Raka Pratama',
      'member_number': '230101061',
      'whatsapp': '6281234567804',
      'created_at': today.subtract(const Duration(days: 28)).toIso8601String(),
    });

    // Pinjaman terlambat 3 hari (Budi - Clean Code)
    final borrowOverdue3 = today.subtract(const Duration(days: 10));
    await db.insert('loans', {
      'book_id': book2,
      'member_id': member1,
      'borrowed_at': borrowOverdue3.toIso8601String(),
      'due_date': borrowOverdue3.add(const Duration(days: 7)).toIso8601String(),
      'returned_at': null,
      'fine_amount': 0,
      'fine_paid': 1,
    });

    // Pinjaman terlambat 5 hari (Sinta - Flutter Apprentice)
    final borrowOverdue5 = today.subtract(const Duration(days: 12));
    await db.insert('loans', {
      'book_id': book3,
      'member_id': member2,
      'borrowed_at': borrowOverdue5.toIso8601String(),
      'due_date': borrowOverdue5.add(const Duration(days: 7)).toIso8601String(),
      'returned_at': null,
      'fine_amount': 0,
      'fine_paid': 1,
    });

    // Pinjaman aktif normal (Made - Algoritma, baru pinjam 2 hari)
    final borrowNormal = today.subtract(const Duration(days: 2));
    await db.insert('loans', {
      'book_id': book1,
      'member_id': member3,
      'borrowed_at': borrowNormal.toIso8601String(),
      'due_date': borrowNormal.add(const Duration(days: 7)).toIso8601String(),
      'returned_at': null,
      'fine_amount': 0,
      'fine_paid': 1,
    });

    // Pinjaman selesai tepat waktu (Made - Basis Data)
    final borrowPast = today.subtract(const Duration(days: 14));
    await db.insert('loans', {
      'book_id': book4,
      'member_id': member3,
      'borrowed_at': borrowPast.toIso8601String(),
      'due_date': borrowPast.add(const Duration(days: 7)).toIso8601String(),
      'returned_at': borrowPast.add(const Duration(days: 5)).toIso8601String(),
      'fine_amount': 0,
      'fine_paid': 1,
    });
  }
}
