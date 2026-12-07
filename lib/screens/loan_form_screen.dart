import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../logic/fuzzy_search.dart';
import '../logic/loan_rules.dart';
import '../logic/reminder_formatter.dart';
import '../models/book.dart';
import '../models/member.dart';
import '../providers/library_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/arkhio_patterns.dart';
import '../widgets/glass_card.dart';
import '../widgets/mesh_background.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class LoanFormScreen extends ConsumerStatefulWidget {
  final int? preselectedBookId;
  final int? preselectedMemberId;

  const LoanFormScreen({
    super.key,
    this.preselectedBookId,
    this.preselectedMemberId,
  });

  @override
  ConsumerState<LoanFormScreen> createState() => _LoanFormScreenState();
}

class _LoanFormScreenState extends ConsumerState<LoanFormScreen> {
  static const _debounceDuration = Duration(milliseconds: 1000);
  static const _minQueryLength = 3;

  int? _selectedBookId;
  int? _selectedMemberId;
  bool _isSubmitting = false;

  // Member debounced search state
  final _memberSearchController = TextEditingController();
  Timer? _memberDebounce;
  String _memberAppliedQuery = '';
  bool _memberWaitingDebounce = false;

  // Book debounced search state
  final _bookSearchController = TextEditingController();
  Timer? _bookDebounce;
  String _bookAppliedQuery = '';
  bool _bookWaitingDebounce = false;

  @override
  void initState() {
    super.initState();
    _selectedBookId = widget.preselectedBookId;
    _selectedMemberId = widget.preselectedMemberId;
  }

  @override
  void dispose() {
    _memberDebounce?.cancel();
    _bookDebounce?.cancel();
    _memberSearchController.dispose();
    _bookSearchController.dispose();
    super.dispose();
  }

  void _onMemberSearchChanged(String raw) {
    final trimmed = raw.trim();
    _memberDebounce?.cancel();

    if (trimmed.length < _minQueryLength) {
      setState(() {
        _memberAppliedQuery = '';
        _memberWaitingDebounce = false;
      });
      return;
    }

    setState(() => _memberWaitingDebounce = true);
    _memberDebounce = Timer(_debounceDuration, () {
      if (!mounted) return;
      setState(() {
        _memberAppliedQuery = trimmed;
        _memberWaitingDebounce = false;
      });
    });
  }

  void _onBookSearchChanged(String raw) {
    final trimmed = raw.trim();
    _bookDebounce?.cancel();

    if (trimmed.length < _minQueryLength) {
      setState(() {
        _bookAppliedQuery = '';
        _bookWaitingDebounce = false;
      });
      return;
    }

    setState(() => _bookWaitingDebounce = true);
    _bookDebounce = Timer(_debounceDuration, () {
      if (!mounted) return;
      setState(() {
        _bookAppliedQuery = trimmed;
        _bookWaitingDebounce = false;
      });
    });
  }

  Future<void> _scanIsbnToSelectBook() async {
    final code = await context.push<String>('/scanner');
    if (code == null || code.trim().isEmpty || !mounted) return;

    final found = await ref.read(bookServiceProvider).findByIsbn(code);
    if (!mounted) return;

    if (found == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Buku dengan ISBN $code belum terdaftar di katalog.'),
        ),
      );
      return;
    }

    _bookDebounce?.cancel();
    _bookSearchController.clear();
    setState(() {
      _selectedBookId = found.book.id;
      _bookAppliedQuery = '';
      _bookWaitingDebounce = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Buku dipilih: ${found.book.title}')),
    );
  }

  Future<void> _submit() async {
    if (_selectedBookId == null || _selectedMemberId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih anggota dan buku terlebih dahulu.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref.read(libraryActionsProvider).borrowBook(
            bookId: _selectedBookId!,
            memberId: _selectedMemberId!,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Peminjaman berhasil dicatat.')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booksAsync = ref.watch(booksProvider);
    final membersAsync = ref.watch(membersProvider);
    final rules = ref.watch(loanRulesProvider);
    final dueDatePreview = DateFormat('d MMM yyyy', 'id_ID')
        .format(rules.calculateDueDate(DateTime.now()));

    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Transaksi Peminjaman')),
        body: booksAsync.when(
          loading: () => const LoadingStateView(itemCount: 3),
          error: (err, _) => ErrorStateView(
            message: err.toString(),
            onRetry: () => ref.read(libraryActionsProvider).refreshAll(),
          ),
          data: (books) {
            return membersAsync.when(
              loading: () => const LoadingStateView(itemCount: 3),
              error: (err, _) => ErrorStateView(
                message: err.toString(),
                onRetry: () => ref.read(libraryActionsProvider).refreshAll(),
              ),
              data: (members) {
                if (books.isEmpty || members.isEmpty) {
                  return EmptyStateView(
                    title: 'Data belum lengkap',
                    message: books.isEmpty
                        ? 'Tambahkan minimal 1 buku sebelum mencatat peminjaman.'
                        : 'Tambahkan minimal 1 anggota sebelum mencatat peminjaman.',
                  );
                }

                BookWithAvailability? selectedBook;
                for (final b in books) {
                  if (b.book.id == _selectedBookId) selectedBook = b;
                }

                MemberSummary? selectedMember;
                for (final m in members) {
                  if (m.member.id == _selectedMemberId) selectedMember = m;
                }

                final memberMatches = _memberAppliedQuery.isEmpty
                    ? <MemberSummary>[]
                    : FuzzySearch.filterAndRank(
                        members,
                        _memberAppliedQuery,
                        (m) => '${m.member.name} ${m.member.memberNumber}',
                      );

                final bookMatches = _bookAppliedQuery.isEmpty
                    ? <BookWithAvailability>[]
                    : FuzzySearch.filterAndRank(
                        books,
                        _bookAppliedQuery,
                        (b) =>
                            '${b.book.title} ${b.book.author} ${b.book.isbn}',
                      );

                LoanEligibilityResult? eligibility;
                if (selectedBook != null && selectedMember != null) {
                  eligibility = rules.checkBorrowEligibility(
                    activeLoansCount: selectedMember.activeLoansCount,
                    unpaidFine: selectedMember.unpaidFine,
                    availableCopies: selectedBook.availableCopies,
                    memberName: selectedMember.member.name,
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                  children: [
                    // Info jatuh tempo
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            LucideIcons.calendarClock,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Lama pinjam ${rules.policy.loanDurationDays} hari · Jatuh tempo $dueDatePreview',
                              style: AppTypography.caption(
                                color: AppColors.inkPrimary,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 1. Pilih Anggota (Search-only, min 3 huruf, debounce 2.5 detik)
                    GlassCard(
                      frosted: true,
                      borderRadius: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pilih Anggota',
                            style: AppTypography.sectionTitle(),
                          ),
                          const SizedBox(height: 10),
                          if (selectedMember != null)
                            _SelectedMemberTile(
                              summary: selectedMember,
                              onClear: () =>
                                  setState(() => _selectedMemberId = null),
                            )
                          else ...[
                            TextField(
                              controller: _memberSearchController,
                              onChanged: _onMemberSearchChanged,
                              decoration: const InputDecoration(
                                hintText: 'Cari nama atau NIM (min. 3 huruf)...',
                                prefixIcon: Icon(LucideIcons.search, size: 18),
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (_memberWaitingDebounce)
                              _SearchStatusHint(
                                text: 'Mencari anggota...',
                                showSpinner: true,
                              )
                            else if (_memberSearchController.text.trim().length <
                                _minQueryLength)
                              const _SearchStatusHint(
                                text:
                                    'Ketik minimal 3 huruf, hasil muncul otomatis setelah jeda 1 detik.',
                              )
                            else if (memberMatches.isEmpty)
                              _SearchStatusHint(
                                text:
                                    'Anggota tidak ditemukan untuk "$_memberAppliedQuery".',
                              )
                            else
                              Column(
                                children: memberMatches.take(5).map((m) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: ListTile(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        side: const BorderSide(
                                          color: AppColors.glassLine,
                                        ),
                                      ),
                                      tileColor: Colors.white,
                                      leading: MemberGeoAvatar(
                                        name: m.member.name,
                                        seed: m.member.memberNumber,
                                        size: 38,
                                      ),
                                      title: Text(
                                        m.member.name,
                                        style: AppTypography.cardTitle(),
                                      ),
                                      subtitle: Text(
                                        'NIM ${m.member.memberNumber} · ${m.activeLoansCount}/3 aktif',
                                        style: AppTypography.caption(),
                                      ),
                                      trailing: m.hasUnpaidFine
                                          ? StatusBadge(
                                              label: ReminderFormatter
                                                  .formatRupiah(m.unpaidFine),
                                              tone: BadgeTone.danger,
                                              showDot: false,
                                            )
                                          : const Icon(
                                              LucideIcons.plus,
                                              size: 18,
                                              color: AppColors.primary,
                                            ),
                                      onTap: () {
                                        _memberDebounce?.cancel();
                                        _memberSearchController.clear();
                                        setState(() {
                                          _selectedMemberId = m.member.id;
                                          _memberAppliedQuery = '';
                                          _memberWaitingDebounce = false;
                                        });
                                      },
                                    ),
                                  );
                                }).toList(),
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 2. Pilih Buku (Search-only min 3 huruf, debounce 2.5 detik + Scan ISBN)
                    GlassCard(
                      frosted: true,
                      borderRadius: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Pilih Buku',
                                style: AppTypography.sectionTitle(),
                              ),
                              FilledButton.icon(
                                onPressed: _scanIsbnToSelectBook,
                                icon: const Icon(
                                  LucideIcons.scanBarcode,
                                  size: 15,
                                ),
                                label: const Text('Scan ISBN'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.deepNavy,
                                  minimumSize: const Size(0, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (selectedBook != null)
                            _SelectedBookTile(
                              item: selectedBook,
                              onClear: () =>
                                  setState(() => _selectedBookId = null),
                            )
                          else ...[
                            TextField(
                              controller: _bookSearchController,
                              onChanged: _onBookSearchChanged,
                              decoration: const InputDecoration(
                                hintText:
                                    'Cari judul, penulis, atau ISBN (min. 3 huruf)...',
                                prefixIcon: Icon(LucideIcons.search, size: 18),
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (_bookWaitingDebounce)
                              const _SearchStatusHint(
                                text: 'Mencari buku...',
                                showSpinner: true,
                              )
                            else if (_bookSearchController.text.trim().length <
                                _minQueryLength)
                              const _SearchStatusHint(
                                text:
                                    'Ketik minimal 3 huruf (jeda 1 detik) atau langsung pakai Scan ISBN.',
                              )
                            else if (bookMatches.isEmpty)
                              _SearchStatusHint(
                                text:
                                    'Buku tidak ditemukan untuk "$_bookAppliedQuery".',
                              )
                            else
                              Column(
                                children: bookMatches.take(5).map((b) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: ListTile(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        side: const BorderSide(
                                          color: AppColors.glassLine,
                                        ),
                                      ),
                                      tileColor: Colors.white,
                                      leading: BookCoverTile(
                                        seed: b.book.isbn,
                                        coverPath: b.book.coverPath,
                                        width: 36,
                                        height: 46,
                                      ),
                                      title: Text(
                                        b.book.title,
                                        style: AppTypography.cardTitle(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      subtitle: Text(
                                        '${b.book.author} · ${b.availableCopies}/${b.book.totalCopies} tersedia',
                                        style: AppTypography.caption(),
                                      ),
                                      trailing: StatusBadge(
                                        label: b.isAvailable
                                            ? 'Tersedia'
                                            : 'Habis',
                                        tone: b.isAvailable
                                            ? BadgeTone.success
                                            : BadgeTone.danger,
                                        showDot: false,
                                      ),
                                      onTap: () {
                                        _bookDebounce?.cancel();
                                        _bookSearchController.clear();
                                        setState(() {
                                          _selectedBookId = b.book.id;
                                          _bookAppliedQuery = '';
                                          _bookWaitingDebounce = false;
                                        });
                                      },
                                    ),
                                  );
                                }).toList(),
                              ),
                          ],
                        ],
                      ),
                    ),

                    if (eligibility != null && !eligibility.allowed) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.dangerBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              LucideIcons.circleAlert,
                              size: 18,
                              color: AppColors.danger,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                eligibility.message!,
                                style: AppTypography.body(
                                  color: const Color(0xFF991B1B),
                                ).copyWith(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: (_isSubmitting ||
                              _selectedBookId == null ||
                              _selectedMemberId == null ||
                              (eligibility != null && !eligibility.allowed))
                          ? null
                          : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Konfirmasi Peminjaman'),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _SearchStatusHint extends StatelessWidget {
  final String text;
  final bool showSpinner;

  const _SearchStatusHint({
    required this.text,
    this.showSpinner = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showSpinner) ...[
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(text, style: AppTypography.caption()),
        ),
      ],
    );
  }
}

class _SelectedMemberTile extends StatelessWidget {
  final MemberSummary summary;
  final VoidCallback onClear;

  const _SelectedMemberTile({
    required this.summary,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primarySoft.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          MemberGeoAvatar(
            name: summary.member.name,
            seed: summary.member.memberNumber,
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(summary.member.name, style: AppTypography.cardTitle()),
                Text(
                  'NIM ${summary.member.memberNumber} · ${summary.activeLoansCount}/3 buku aktif',
                  style: AppTypography.caption(),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onClear, child: const Text('Ganti')),
        ],
      ),
    );
  }
}

class _SelectedBookTile extends StatelessWidget {
  final BookWithAvailability item;
  final VoidCallback onClear;

  const _SelectedBookTile({
    required this.item,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primarySoft.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          BookCoverTile(
            seed: item.book.isbn,
            coverPath: item.book.coverPath,
            width: 38,
            height: 48,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.book.title,
                  style: AppTypography.cardTitle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${item.book.author} · ${item.availableCopies}/${item.book.totalCopies} tersedia',
                  style: AppTypography.caption(),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onClear, child: const Text('Ganti')),
        ],
      ),
    );
  }
}
