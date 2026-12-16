import 'package:arkhio/app.dart';
import 'package:arkhio/models/book.dart';
import 'package:arkhio/models/member.dart';
import 'package:arkhio/providers/auth_provider.dart';
import 'package:arkhio/providers/library_providers.dart';
import 'package:arkhio/screens/member_form_screen.dart';
import 'package:arkhio/services/auth_service.dart';
import 'package:arkhio/services/book_service.dart';
import 'package:arkhio/services/database_helper.dart';
import 'package:arkhio/services/loan_service.dart';
import 'package:arkhio/services/member_service.dart';
import 'package:arkhio/widgets/ocr_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  group('SQLite End-to-End CRUD & Business Rules', () {
    late DatabaseHelper dbHelper;
    late BookService bookService;
    late MemberService memberService;
    late LoanService loanService;

    setUp(() {
      dbHelper = DatabaseHelper.forTesting(inMemoryDatabasePath);
      bookService = BookService(dbHelper: dbHelper);
      memberService = MemberService(dbHelper: dbHelper);
      loanService = LoanService(
        dbHelper: dbHelper,
        bookService: bookService,
        memberService: memberService,
      );
    });

    tearDown(() async {
      await dbHelper.close();
    });

    test('CRUD buku dan anggota bekerja serta menolak hapus saat ada pinjaman aktif', () async {
      final bookId = await bookService.insertBook(
        Book(
          title: 'Design Patterns',
          author: 'Gang of Four',
          isbn: '978-020-1633-61-0',
          totalCopies: 1,
          createdAt: DateTime(2026, 12, 1),
        ),
      );
      final memberId = await memberService.insertMember(
        Member(
          name: 'Dina Larasati',
          memberNumber: '230101099',
          createdAt: DateTime(2026, 12, 1),
        ),
      );

      // Borrow the only copy
      final loanId = await loanService.borrowBook(
        bookId: bookId,
        memberId: memberId,
        borrowedAt: DateTime(2026, 12, 1),
      );

      // Book availability becomes 0 -> second borrow rejected
      final bookAfterBorrow = await bookService.getBookWithAvailability(bookId);
      expect(bookAfterBorrow?.availableCopies, 0);
      await expectLater(
        loanService.borrowBook(bookId: bookId, memberId: memberId),
        throwsA(isA<AppException>()),
      );

      // Deleting book with active loan is rejected
      await expectLater(
        bookService.deleteBook(bookId),
        throwsA(isA<AppException>()),
      );

      // Return on day 10 -> fine Rp3.000 unpaid -> blocks next borrow
      final returnResult = await loanService.returnBook(
        loanId: loanId,
        returnDate: DateTime(2026, 12, 11),
        payFineImmediately: false,
      );
      expect(returnResult.overdueDays, 3);
      expect(returnResult.fineAmount, 3000);
      expect(returnResult.finePaid, isFalse);

      await expectLater(
        loanService.borrowBook(bookId: bookId, memberId: memberId),
        throwsA(isA<AppException>()),
      );

      // Pay fine -> member can borrow again and can be deleted after returning
      await loanService.markFinePaid(loanId);
      final summaryAfterPay = await memberService.getMemberSummary(memberId);
      expect(summaryAfterPay?.unpaidFine, 0);

      await bookService.deleteBook(bookId);
      final deletedBook = await bookService.getBookWithAvailability(bookId);
      expect(deletedBook, isNull);
    });

    test('Maksimal 3 buku aktif per anggota: pinjaman ke-4 ditolak di SQLite', () async {
      final books = await bookService.getAllBooksWithAvailability();
      final memberId = await memberService.insertMember(
        Member(
          name: 'Andi Wijaya',
          memberNumber: '230101088',
          createdAt: DateTime(2026, 12, 1),
        ),
      );

      await loanService.borrowBook(bookId: books[0].book.id!, memberId: memberId);
      await loanService.borrowBook(bookId: books[1].book.id!, memberId: memberId);
      await loanService.borrowBook(bookId: books[2].book.id!, memberId: memberId);

      await expectLater(
        loanService.borrowBook(bookId: books[3].book.id!, memberId: memberId),
        throwsA(
          predicate<AppException>((e) => e.message.contains('3 buku')),
        ),
      );
    });

    test('Tambah anggota Pengelola tersimpan di SQLite dan dapat login di AuthService', () async {
      SharedPreferences.setMockInitialValues({});
      final authService = AuthService();

      final err1 = await authService.upsertAdminAccount(
        email: 'pengelola1@arkhio.id',
        password: 'password1',
      );
      expect(err1, isNull);

      final err2 = await authService.upsertAdminAccount(
        email: 'pengelola2@arkhio.id',
        password: 'password2',
      );
      expect(err2, isNull);

      // Duplicate email rejected
      final errDup = await authService.upsertAdminAccount(
        email: 'pengelola1@arkhio.id',
        password: 'password3',
      );
      expect(errDup, isNotNull);

      // Both managers and default admin can log in
      expect(
        await authService.login(
          email: 'pengelola1@arkhio.id',
          password: 'password1',
        ),
        isNull,
      );
      expect(
        await authService.login(
          email: 'pengelola2@arkhio.id',
          password: 'password2',
        ),
        isNull,
      );
      expect(
        await authService.login(
          email: AuthService.defaultEmail,
          password: AuthService.defaultPassword,
        ),
        isNull,
      );

      // Save manager member in SQLite and verify role & adminEmail
      final managerId = await memberService.insertMember(
        Member(
          name: 'Putu Pengelola',
          memberNumber: '2401020049',
          role: MemberRole.manager,
          adminEmail: 'pengelola1@arkhio.id',
          createdAt: DateTime(2026, 12, 16),
        ),
      );
      final saved = await memberService.getMemberSummary(managerId);
      expect(saved?.member.role, MemberRole.manager);
      expect(saved?.member.isManager, isTrue);
      expect(saved?.member.adminEmail, 'pengelola1@arkhio.id');

      // Removing admin account revokes login
      await authService.removeAdminAccount('pengelola1@arkhio.id');
      expect(
        await authService.login(
          email: 'pengelola1@arkhio.id',
          password: 'password1',
        ),
        isNotNull,
      );
    });
  });

  group('Arkhio Live UI & Navigation Smoke Test', () {
    testWidgets('Alur Onboarding 3 slide -> Login -> 4 tab utama & Fuzzy Search', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final dbHelper = DatabaseHelper.forTesting(inMemoryDatabasePath);
      final bookService = BookService(dbHelper: dbHelper);
      final memberService = MemberService(dbHelper: dbHelper);
      final loanService = LoanService(
        dbHelper: dbHelper,
        bookService: bookService,
        memberService: memberService,
      );

      final seededBooks =
          await tester.runAsync(() => bookService.getAllBooksWithAvailability());
      final seededMembers =
          await tester.runAsync(() => memberService.getAllMemberSummaries());
      final seededLoans =
          await tester.runAsync(() => loanService.getAllLoanDetails());

      final authNotifier = AuthNotifier(
        AuthService(),
        initialState: const AuthState(
          isInitialized: true,
          onboardingDone: false,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authNotifierProvider.overrideWith((ref) => authNotifier),
            booksProvider.overrideWith((ref) async => seededBooks!),
            membersProvider.overrideWith((ref) async => seededMembers!),
            loansProvider.overrideWith((ref) async => seededLoans!),
          ],
          child: const ArkhioApp(),
        ),
      );

      await tester.pumpAndSettle();

      // 0. Onboarding 3 slides
      expect(find.text('Kelola rak buku kelas tanpa ribet'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('Pinjam, kembali, dan hitung denda otomatis'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('Scan sekali, gabung kata cepat'), findsOneWidget);
      await tester.tap(find.text('Mulai Masuk'));
      await tester.pumpAndSettle();

      // 0b. Login screen (production email & password input)
      expect(find.text('Masuk ke Arkhio'), findsOneWidget);
      final loginFields = find.byType(TextFormField);
      await tester.enterText(loginFields.at(0), AuthService.defaultEmail);
      await tester.enterText(loginFields.at(1), AuthService.defaultPassword);
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      // 1. Dashboard renders summary, fines overview & overdue section
      expect(find.text('Arkhio'), findsWidgets);
      expect(find.text('Ringkasan Perpustakaan'), findsOneWidget);
      expect(find.text('Ringkasan Denda'), findsOneWidget);
      expect(find.text('Perlu Perhatian'), findsOneWidget);

      // 2. Navigate to Buku tab & test Fuzzy Search with typo "algortima"
      await tester.tap(find.text('Buku'));
      await tester.pumpAndSettle();
      expect(find.text('Katalog Buku'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'algortima');
      await tester.pumpAndSettle();
      expect(find.text('Algoritma & Pemrograman'), findsOneWidget);
      expect(find.text('Clean Code'), findsNothing);

      // 3. Navigate to Pinjam tab & switch to Terlambat segment
      await tester.tap(find.text('Pinjam'));
      await tester.pumpAndSettle();
      expect(find.text('Pinjaman & Denda'), findsOneWidget);
      expect(find.textContaining('Terlambat'), findsWidgets);

      // 4. Navigate to Anggota tab
      await tester.tap(find.text('Anggota'));
      await tester.pumpAndSettle();
      expect(find.text('Data Anggota'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);

      await tester.runAsync(() => dbHelper.close());
    });

    testWidgets('OCR Combiner Sheet menggabungkan 2 kata berurutan + format huruf', (tester) async {
      String? pickedResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    pickedResult = await showOcrCombinerSheet(
                      context: context,
                      title: 'Pilih Judul',
                      lines: const ['ATOMIC', 'HABITS', 'James Clear'],
                    );
                  },
                  child: const Text('Buka Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Sheet'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ATOMIC'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('HABITS'));
      await tester.pumpAndSettle();

      // Default Title Case -> "Atomic Habits"
      expect(find.text('Atomic Habits'), findsOneWidget);

      // Switch to lowercase
      await tester.tap(find.text('lowercase'));
      await tester.pumpAndSettle();
      expect(find.text('atomic habits'), findsOneWidget);

      // Switch back to Kapital Awal & apply
      await tester.tap(find.text('Kapital Awal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gunakan Teks Ini'));
      await tester.pumpAndSettle();

      expect(pickedResult, 'Atomic Habits');
    });

    testWidgets('Form Tambah Anggota default Anggota Peminjam dan toggle Pengelola memunculkan akun login', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: MemberFormScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Anggota Peminjam'), findsOneWidget);
      expect(find.text('Pengelola'), findsOneWidget);
      expect(find.text('Akun Login Pengelola'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Simpan Anggota'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Simpan Anggota'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Pengelola'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Pengelola'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Simpan Pengelola'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Akun Login Pengelola'), findsOneWidget);
      expect(find.text('Email Pengelola'), findsOneWidget);
      expect(find.text('Password Pengelola'), findsOneWidget);
      expect(find.text('Simpan Pengelola'), findsOneWidget);
    });
  });
}
