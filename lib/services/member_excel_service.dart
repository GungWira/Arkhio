import 'dart:io';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../logic/reminder_formatter.dart';
import '../models/member.dart';
import 'database_helper.dart';
import 'member_service.dart';

class MemberImportResult {
  final int inserted;
  final int skippedDuplicate;
  final int invalidRows;

  const MemberImportResult({
    required this.inserted,
    required this.skippedDuplicate,
    required this.invalidRows,
  });
}

class MemberExcelService {
  const MemberExcelService._();

  static Future<String> generateTemplateFile() async {
    final excel = Excel.createExcel();
    const sheetName = 'Anggota';
    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != sheetName) {
      excel.rename(defaultSheet, sheetName);
    }

    final sheet = excel[sheetName];
    sheet.appendRow([
      TextCellValue('Nama'),
      TextCellValue('NIM'),
      TextCellValue('No WhatsApp'),
    ]);
    sheet.appendRow([
      TextCellValue('Putu Mahendra'),
      TextCellValue('230101070'),
      TextCellValue('081234567890'),
    ]);
    sheet.appendRow([
      TextCellValue('Ni Luh Ayu'),
      TextCellValue('230101071'),
      TextCellValue('6281234567891'),
    ]);

    final bytes = excel.encode();
    if (bytes == null) {
      throw const AppException('Gagal membuat file template Excel.');
    }

    final dir = await getApplicationDocumentsDirectory();
    final filePath = p.join(dir.path, 'Template_Anggota_Arkhio.xlsx');
    await File(filePath).writeAsBytes(bytes, flush: true);
    return filePath;
  }

  static Future<void> shareTemplate() async {
    final filePath = await generateTemplateFile();
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath)],
        text: 'Template import data anggota Arkhio (.xlsx)',
        subject: 'Template_Anggota_Arkhio.xlsx',
      ),
    );
  }

  static Future<MemberImportResult?> pickAndImport(
    MemberService memberService,
  ) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
    );
    if (picked.isEmpty) return null;

    final filePath = picked.single.path;
    if (filePath == null) {
      throw const AppException('File Excel tidak dapat dibaca.');
    }

    final bytes = await File(filePath).readAsBytes();
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) {
      throw const AppException('File Excel kosong.');
    }

    final firstSheet = excel.tables.values.first;
    var inserted = 0;
    var skippedDuplicate = 0;
    var invalidRows = 0;

    for (var i = 1; i < firstSheet.rows.length; i++) {
      final row = firstSheet.rows[i];
      if (row.isEmpty) continue;

      final name = _cellToString(row.isNotEmpty ? row[0] : null);
      final nim = _cellToString(row.length > 1 ? row[1] : null);
      final rawWa = _cellToString(row.length > 2 ? row[2] : null);

      if (name.isEmpty && nim.isEmpty && rawWa.isEmpty) continue;
      if (name.length < 2 || nim.length < 4) {
        invalidRows++;
        continue;
      }

      final normalizedWa = ReminderFormatter.normalizeWhatsappNumber(rawWa);
      try {
        await memberService.insertMember(
          Member(
            name: name,
            memberNumber: nim,
            whatsapp: normalizedWa.isEmpty ? null : normalizedWa,
            createdAt: DateTime.now(),
          ),
        );
        inserted++;
      } on AppException {
        skippedDuplicate++;
      }
    }

    return MemberImportResult(
      inserted: inserted,
      skippedDuplicate: skippedDuplicate,
      invalidRows: invalidRows,
    );
  }

  static String _cellToString(Data? cell) {
    final value = cell?.value;
    if (value == null) return '';
    return value.toString().trim();
  }
}
