import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../logic/loan_rules.dart';
import '../logic/reminder_formatter.dart';
import '../models/loan.dart';

enum ReportPeriod { daily, weekly, monthly, all }

extension ReportPeriodLabel on ReportPeriod {
  String get label => switch (this) {
        ReportPeriod.daily => 'Harian',
        ReportPeriod.weekly => 'Mingguan',
        ReportPeriod.monthly => 'Bulanan',
        ReportPeriod.all => 'Semua',
      };

  String get subtitle => switch (this) {
        ReportPeriod.daily => 'Hari ini',
        ReportPeriod.weekly => '7 hari terakhir',
        ReportPeriod.monthly => '30 hari terakhir',
        ReportPeriod.all => 'Seluruh periode',
      };
}

class ReportSummary {
  final ReportPeriod period;
  final List<LoanDetail> loans;
  final int totalBorrowed;
  final int totalReturned;
  final int totalActive;
  final int totalOverdue;
  final int collectedFines;
  final int unpaidReturnedFines;
  final int runningOverdueFines;
  final List<(String title, int count)> topBooks;

  const ReportSummary({
    required this.period,
    required this.loans,
    required this.totalBorrowed,
    required this.totalReturned,
    required this.totalActive,
    required this.totalOverdue,
    required this.collectedFines,
    required this.unpaidReturnedFines,
    required this.runningOverdueFines,
    required this.topBooks,
  });

  int get totalOutstandingFines => unpaidReturnedFines + runningOverdueFines;
}

class ReportService {
  const ReportService._();

  static ReportSummary buildSummary({
    required ReportPeriod period,
    required List<LoanDetail> allLoans,
    required LoanRules rules,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);

    final filtered = allLoans.where((detail) {
      final borrowed = DateTime(
        detail.loan.borrowedAt.year,
        detail.loan.borrowedAt.month,
        detail.loan.borrowedAt.day,
      );
      return switch (period) {
        ReportPeriod.daily => borrowed == today,
        ReportPeriod.weekly =>
          !borrowed.isBefore(today.subtract(const Duration(days: 6))),
        ReportPeriod.monthly =>
          !borrowed.isBefore(today.subtract(const Duration(days: 29))),
        ReportPeriod.all => true,
      };
    }).toList();

    var totalReturned = 0;
    var totalActive = 0;
    var totalOverdue = 0;
    var collectedFines = 0;
    var unpaidReturnedFines = 0;
    var runningOverdueFines = 0;
    final bookCounts = <String, int>{};

    for (final detail in filtered) {
      bookCounts[detail.bookTitle] = (bookCounts[detail.bookTitle] ?? 0) + 1;
      if (detail.loan.isReturned) {
        totalReturned++;
        if (detail.loan.fineAmount > 0) {
          if (detail.loan.finePaid) {
            collectedFines += detail.loan.fineAmount;
          } else {
            unpaidReturnedFines += detail.loan.fineAmount;
          }
        }
      } else {
        totalActive++;
        final overdue = rules.calculateOverdueDays(
          borrowedAt: detail.loan.borrowedAt,
          checkDate: current,
        );
        if (overdue > 0) {
          totalOverdue++;
          runningOverdueFines += rules.calculateFine(
            borrowedAt: detail.loan.borrowedAt,
            returnDate: current,
          );
        }
      }
    }

    final topBooks = bookCounts.entries
        .map((e) => (e.key, e.value))
        .toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));

    return ReportSummary(
      period: period,
      loans: filtered,
      totalBorrowed: filtered.length,
      totalReturned: totalReturned,
      totalActive: totalActive,
      totalOverdue: totalOverdue,
      collectedFines: collectedFines,
      unpaidReturnedFines: unpaidReturnedFines,
      runningOverdueFines: runningOverdueFines,
      topBooks: topBooks.take(5).toList(),
    );
  }

  static Future<String> exportExcel({
    required ReportSummary summary,
    required LoanRules rules,
  }) async {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();
    const summarySheetName = 'Ringkasan';
    if (defaultSheet != null && defaultSheet != summarySheetName) {
      excel.rename(defaultSheet, summarySheetName);
    }

    final now = DateTime.now();
    final dateFmt = DateFormat('dd/MM/yyyy');

    final s1 = excel[summarySheetName];
    s1.appendRow([TextCellValue('Laporan Pengelolaan Perpustakaan - Arkhio')]);
    s1.appendRow([
      TextCellValue('Periode'),
      TextCellValue('${summary.period.label} (${summary.period.subtitle})'),
    ]);
    s1.appendRow([
      TextCellValue('Tanggal Cetak'),
      TextCellValue(dateFmt.format(now)),
    ]);
    s1.appendRow([TextCellValue('')]);
    s1.appendRow([TextCellValue('Indikator'), TextCellValue('Nilai')]);
    s1.appendRow([
      TextCellValue('Total Peminjaman'),
      IntCellValue(summary.totalBorrowed),
    ]);
    s1.appendRow([
      TextCellValue('Buku Dikembalikan'),
      IntCellValue(summary.totalReturned),
    ]);
    s1.appendRow([
      TextCellValue('Masih Dipinjam'),
      IntCellValue(summary.totalActive),
    ]);
    s1.appendRow([
      TextCellValue('Pinjaman Terlambat'),
      IntCellValue(summary.totalOverdue),
    ]);
    s1.appendRow([
      TextCellValue('Denda Terkumpul'),
      TextCellValue(ReminderFormatter.formatRupiah(summary.collectedFines)),
    ]);
    s1.appendRow([
      TextCellValue('Denda Belum Lunas (termasuk berjalan)'),
      TextCellValue(
        ReminderFormatter.formatRupiah(summary.totalOutstandingFines),
      ),
    ]);

    final s2 = excel['Daftar Pinjaman'];
    s2.appendRow([
      TextCellValue('No'),
      TextCellValue('Judul Buku'),
      TextCellValue('Anggota'),
      TextCellValue('NIM'),
      TextCellValue('Tanggal Pinjam'),
      TextCellValue('Jatuh Tempo'),
      TextCellValue('Status'),
      TextCellValue('Denda'),
    ]);

    for (var i = 0; i < summary.loans.length; i++) {
      final d = summary.loans[i];
      final isReturned = d.loan.isReturned;
      final overdue = isReturned
          ? 0
          : rules.calculateOverdueDays(
              borrowedAt: d.loan.borrowedAt,
              checkDate: now,
            );
      final fine = isReturned
          ? d.loan.fineAmount
          : rules.calculateFine(
              borrowedAt: d.loan.borrowedAt,
              returnDate: now,
            );
      final status = isReturned
          ? (d.loan.fineAmount > 0 && !d.loan.finePaid
              ? 'Dikembalikan (Belum Lunas)'
              : 'Selesai')
          : (overdue > 0 ? 'Terlambat $overdue hari' : 'Aktif');

      s2.appendRow([
        IntCellValue(i + 1),
        TextCellValue(d.bookTitle),
        TextCellValue(d.memberName),
        TextCellValue(d.memberNumber),
        TextCellValue(dateFmt.format(d.loan.borrowedAt)),
        TextCellValue(dateFmt.format(d.loan.dueDate)),
        TextCellValue(status),
        TextCellValue(ReminderFormatter.formatRupiah(fine)),
      ]);
    }

    final bytes = excel.encode();
    final dir = await getApplicationDocumentsDirectory();
    final fileName =
        'Laporan_Arkhio_${summary.period.label}_${DateFormat('yyyyMMdd').format(now)}.xlsx';
    final filePath = p.join(dir.path, fileName);
    await File(filePath).writeAsBytes(bytes!, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath)],
        subject: fileName,
        text: 'Laporan ${summary.period.label} Arkhio (.xlsx)',
      ),
    );
    return filePath;
  }

  static Future<String> exportPdf({
    required ReportSummary summary,
    required LoanRules rules,
  }) async {
    final doc = pw.Document();
    final now = DateTime.now();
    final dateFmt = DateFormat('dd/MM/yyyy');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Arkhio - Laporan Pengelolaan Perpustakaan',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromInt(0xFF0B1B3F),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Periode: ${summary.period.label} (${summary.period.subtitle})',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
              pw.Text(
                'Dicetak: ${dateFmt.format(now)}',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headerDecoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF1D63ED),
            ),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            cellStyle: const pw.TextStyle(fontSize: 10),
            headers: const ['Indikator Kinerja', 'Nilai'],
            data: [
              ['Total Peminjaman', '${summary.totalBorrowed}'],
              ['Buku Dikembalikan', '${summary.totalReturned}'],
              ['Masih Dipinjam', '${summary.totalActive}'],
              ['Pinjaman Terlambat', '${summary.totalOverdue}'],
              [
                'Denda Terkumpul',
                ReminderFormatter.formatRupiah(summary.collectedFines),
              ],
              [
                'Denda Belum Lunas (termasuk berjalan)',
                ReminderFormatter.formatRupiah(summary.totalOutstandingFines),
              ],
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Daftar Transaksi Peminjaman',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          if (summary.loans.isEmpty)
            pw.Text(
              'Tidak ada transaksi peminjaman pada periode ini.',
              style: const pw.TextStyle(fontSize: 10),
            )
          else
            pw.TableHelper.fromTextArray(
              headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF0B1B3F),
              ),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 9,
              ),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const [
                'No',
                'Judul Buku',
                'Anggota',
                'Pinjam',
                'Status',
                'Denda',
              ],
              data: List.generate(summary.loans.length, (i) {
                final d = summary.loans[i];
                final isReturned = d.loan.isReturned;
                final overdue = isReturned
                    ? 0
                    : rules.calculateOverdueDays(
                        borrowedAt: d.loan.borrowedAt,
                        checkDate: now,
                      );
                final fine = isReturned
                    ? d.loan.fineAmount
                    : rules.calculateFine(
                        borrowedAt: d.loan.borrowedAt,
                        returnDate: now,
                      );
                final status = isReturned
                    ? (d.loan.fineAmount > 0 && !d.loan.finePaid
                        ? 'Belum Lunas'
                        : 'Selesai')
                    : (overdue > 0 ? 'Telat ${overdue}h' : 'Aktif');
                return [
                  '${i + 1}',
                  d.bookTitle,
                  '${d.memberName} (${d.memberNumber})',
                  dateFmt.format(d.loan.borrowedAt),
                  status,
                  ReminderFormatter.formatRupiah(fine),
                ];
              }),
            ),
        ],
      ),
    );

    final bytes = await doc.save();
    final dir = await getApplicationDocumentsDirectory();
    final fileName =
        'Laporan_Arkhio_${summary.period.label}_${DateFormat('yyyyMMdd').format(now)}.pdf';
    final filePath = p.join(dir.path, fileName);
    await File(filePath).writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath)],
        subject: fileName,
        text: 'Laporan ${summary.period.label} Arkhio (.pdf)',
      ),
    );
    return filePath;
  }
}
