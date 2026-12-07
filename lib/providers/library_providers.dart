import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../logic/fuzzy_search.dart';
import '../logic/loan_rules.dart';
import '../models/book.dart';
import '../models/loan.dart';
import '../models/member.dart';
import '../services/book_service.dart';
import '../services/cover_storage_service.dart';
import '../services/loan_service.dart';
import '../services/member_service.dart';
import '../services/ocr_service.dart';

final loanRulesProvider = Provider<LoanRules>((ref) => const LoanRules());

final bookServiceProvider = Provider<BookService>((ref) => BookService());
final memberServiceProvider = Provider<MemberService>((ref) => MemberService());
final loanServiceProvider = Provider<LoanService>(
  (ref) => LoanService(
    bookService: ref.watch(bookServiceProvider),
    memberService: ref.watch(memberServiceProvider),
    rules: ref.watch(loanRulesProvider),
  ),
);
final ocrServiceProvider = Provider<OcrService>((ref) => OcrService());
final coverStorageServiceProvider =
    Provider<CoverStorageService>((ref) => CoverStorageService());

final booksProvider = FutureProvider<List<BookWithAvailability>>((ref) async {
  return ref.watch(bookServiceProvider).getAllBooksWithAvailability();
});

final membersProvider = FutureProvider<List<MemberSummary>>((ref) async {
  return ref.watch(memberServiceProvider).getAllMemberSummaries();
});

final loansProvider = FutureProvider<List<LoanDetail>>((ref) async {
  return ref.watch(loanServiceProvider).getAllLoanDetails();
});

final bookDetailProvider =
    FutureProvider.family<BookWithAvailability?, int>((ref, id) async {
  return ref.watch(bookServiceProvider).getBookWithAvailability(id);
});

final bookLoansProvider =
    FutureProvider.family<List<LoanDetail>, int>((ref, bookId) async {
  return ref.watch(loanServiceProvider).getLoansByBook(bookId);
});

final memberDetailProvider =
    FutureProvider.family<MemberSummary?, int>((ref, id) async {
  return ref.watch(memberServiceProvider).getMemberSummary(id);
});

final memberLoansProvider =
    FutureProvider.family<List<LoanDetail>, int>((ref, memberId) async {
  return ref.watch(loanServiceProvider).getLoansByMember(memberId);
});

enum BookAvailabilityFilter { all, available, unavailable }

final bookSearchQueryProvider = StateProvider<String>((ref) => '');
final bookAvailabilityFilterProvider =
    StateProvider<BookAvailabilityFilter>((ref) => BookAvailabilityFilter.all);
final memberSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredBooksProvider =
    Provider<AsyncValue<List<BookWithAvailability>>>((ref) {
  final booksAsync = ref.watch(booksProvider);
  final query = ref.watch(bookSearchQueryProvider);
  final filter = ref.watch(bookAvailabilityFilterProvider);

  return booksAsync.whenData((books) {
    final byStatus = books.where((item) {
      return switch (filter) {
        BookAvailabilityFilter.all => true,
        BookAvailabilityFilter.available => item.isAvailable,
        BookAvailabilityFilter.unavailable => !item.isAvailable,
      };
    }).toList();

    return FuzzySearch.filterAndRank(
      byStatus,
      query,
      (item) => '${item.book.title} ${item.book.author} ${item.book.isbn}',
    );
  });
});

final filteredMembersProvider =
    Provider<AsyncValue<List<MemberSummary>>>((ref) {
  final membersAsync = ref.watch(membersProvider);
  final query = ref.watch(memberSearchQueryProvider);

  return membersAsync.whenData((members) {
    return FuzzySearch.filterAndRank(
      members,
      query,
      (item) => '${item.member.name} ${item.member.memberNumber}',
    );
  });
});

final libraryActionsProvider = Provider<LibraryActions>((ref) {
  return LibraryActions(ref);
});

class LibraryActions {
  final Ref _ref;

  LibraryActions(this._ref);

  void refreshAll() {
    _ref.invalidate(booksProvider);
    _ref.invalidate(membersProvider);
    _ref.invalidate(loansProvider);
  }

  Future<void> addBook(Book book) async {
    await _ref.read(bookServiceProvider).insertBook(book);
    refreshAll();
  }

  Future<void> updateBook(Book book) async {
    await _ref.read(bookServiceProvider).updateBook(book);
    if (book.id != null) {
      _ref.invalidate(bookDetailProvider(book.id!));
    }
    refreshAll();
  }

  Future<void> deleteBook(int id) async {
    await _ref.read(bookServiceProvider).deleteBook(id);
    refreshAll();
  }

  Future<void> addMember(Member member) async {
    await _ref.read(memberServiceProvider).insertMember(member);
    refreshAll();
  }

  Future<void> updateMember(Member member) async {
    await _ref.read(memberServiceProvider).updateMember(member);
    if (member.id != null) {
      _ref.invalidate(memberDetailProvider(member.id!));
    }
    refreshAll();
  }

  Future<void> deleteMember(int id) async {
    await _ref.read(memberServiceProvider).deleteMember(id);
    refreshAll();
  }

  Future<void> borrowBook({
    required int bookId,
    required int memberId,
  }) async {
    await _ref.read(loanServiceProvider).borrowBook(
          bookId: bookId,
          memberId: memberId,
        );
    _ref.invalidate(bookDetailProvider(bookId));
    _ref.invalidate(bookLoansProvider(bookId));
    _ref.invalidate(memberDetailProvider(memberId));
    _ref.invalidate(memberLoansProvider(memberId));
    refreshAll();
  }

  Future<ReturnBookResult> returnBook({
    required int loanId,
    required int bookId,
    required int memberId,
    bool payFineImmediately = false,
  }) async {
    final result = await _ref.read(loanServiceProvider).returnBook(
          loanId: loanId,
          payFineImmediately: payFineImmediately,
        );
    _ref.invalidate(bookDetailProvider(bookId));
    _ref.invalidate(bookLoansProvider(bookId));
    _ref.invalidate(memberDetailProvider(memberId));
    _ref.invalidate(memberLoansProvider(memberId));
    refreshAll();
    return result;
  }

  Future<void> markFinePaid({
    required int loanId,
    required int memberId,
  }) async {
    await _ref.read(loanServiceProvider).markFinePaid(loanId);
    _ref.invalidate(memberDetailProvider(memberId));
    _ref.invalidate(memberLoansProvider(memberId));
    refreshAll();
  }

  Future<void> markAllMemberFinesPaid(int memberId) async {
    await _ref.read(loanServiceProvider).markAllMemberFinesPaid(memberId);
    _ref.invalidate(memberDetailProvider(memberId));
    _ref.invalidate(memberLoansProvider(memberId));
    refreshAll();
  }
}
