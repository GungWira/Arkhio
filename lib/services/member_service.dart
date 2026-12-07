import 'package:sqflite/sqflite.dart';

import '../models/member.dart';
import 'database_helper.dart';

class MemberService {
  final DatabaseHelper _dbHelper;

  MemberService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<MemberSummary>> getAllMemberSummaries() async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT m.*,
        (SELECT COUNT(*) FROM loans l WHERE l.member_id = m.id AND l.returned_at IS NULL) AS active_loans_count,
        (SELECT COALESCE(SUM(l.fine_amount), 0) FROM loans l WHERE l.member_id = m.id AND l.fine_paid = 0) AS unpaid_fine
      FROM members m
      ORDER BY m.name ASC
    ''');

    return rows
        .map(
          (row) => MemberSummary(
            member: Member.fromMap(row),
            activeLoansCount: (row['active_loans_count'] as int?) ?? 0,
            unpaidFine: (row['unpaid_fine'] as int?) ?? 0,
          ),
        )
        .toList();
  }

  Future<MemberSummary?> getMemberSummary(int id) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT m.*,
        (SELECT COUNT(*) FROM loans l WHERE l.member_id = m.id AND l.returned_at IS NULL) AS active_loans_count,
        (SELECT COALESCE(SUM(l.fine_amount), 0) FROM loans l WHERE l.member_id = m.id AND l.fine_paid = 0) AS unpaid_fine
      FROM members m
      WHERE m.id = ?
      LIMIT 1
    ''', [id]);

    if (rows.isEmpty) return null;
    final row = rows.first;
    return MemberSummary(
      member: Member.fromMap(row),
      activeLoansCount: (row['active_loans_count'] as int?) ?? 0,
      unpaidFine: (row['unpaid_fine'] as int?) ?? 0,
    );
  }

  Future<int> insertMember(Member member) async {
    final db = await _dbHelper.database;
    final cleaned = member.copyWith(
      name: member.name.trim(),
      memberNumber: member.memberNumber.trim(),
    );

    try {
      return await db.insert('members', cleaned.toMap());
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const AppException(
          'NIM atau nomor anggota ini sudah terdaftar.',
        );
      }
      rethrow;
    }
  }

  Future<void> updateMember(Member member) async {
    if (member.id == null) {
      throw const AppException('ID anggota tidak valid.');
    }
    final db = await _dbHelper.database;
    final cleaned = member.copyWith(
      name: member.name.trim(),
      memberNumber: member.memberNumber.trim(),
    );

    try {
      await db.update(
        'members',
        cleaned.toMap(),
        where: 'id = ?',
        whereArgs: [member.id],
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const AppException(
          'NIM atau nomor anggota sudah digunakan anggota lain.',
        );
      }
      rethrow;
    }
  }

  Future<void> deleteMember(int id) async {
    final summary = await getMemberSummary(id);
    if (summary == null) return;

    if (summary.activeLoansCount > 0) {
      throw AppException(
        '${summary.member.name} masih punya ${summary.activeLoansCount} buku yang belum dikembalikan.',
      );
    }
    if (summary.unpaidFine > 0) {
      throw AppException(
        '${summary.member.name} masih memiliki denda belum lunas. Lunasi dulu sebelum menghapus.',
      );
    }

    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete('loans', where: 'member_id = ?', whereArgs: [id]);
      await txn.delete('members', where: 'id = ?', whereArgs: [id]);
    });
  }
}
