import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../logic/reminder_formatter.dart';
import '../models/loan.dart';
import '../providers/auth_provider.dart';
import '../providers/library_providers.dart';
import '../services/share_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/arkhio_patterns.dart';
import '../widgets/glass_card.dart';
import '../widgets/return_loan_dialog.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksAsync = ref.watch(booksProvider);
    final loansAsync = ref.watch(loansProvider);
    final rules = ref.watch(loanRulesProvider);
    final todayLabel = DateFormat('EEEE, d MMM yyyy', 'id_ID').format(DateTime.now());

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async => ref.read(libraryActionsProvider).refreshAll(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
          children: [
            // Header
            Row(
              children: [
                const ArkhioBrandMark(size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Arkhio', style: AppTypography.pageTitle()),
                      Text(
                        todayLabel,
                        style: AppTypography.caption(),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => context.push('/loans/new'),
                  icon: const Icon(LucideIcons.plus, size: 16),
                  label: const Text('Pinjam'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Keluar Akun',
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        title: Text(
                          'Keluar dari Arkhio?',
                          style: AppTypography.sectionTitle(),
                        ),
                        content: Text(
                          'Masuk sebagai ${ref.read(authNotifierProvider).state.email ?? 'admin'}. Data buku dan pinjaman tetap aman di perangkat.',
                          style: AppTypography.body(),
                        ),
                        actionsPadding: const EdgeInsets.fromLTRB(
                          20,
                          0,
                          20,
                          20,
                        ),
                        actions: [
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () =>
                                      Navigator.of(ctx).pop(false),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 46),
                                  ),
                                  child: const Text('Batal'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton(
                                  onPressed: () => Navigator.of(ctx).pop(true),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 46),
                                  ),
                                  child: const Text('Keluar'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      await ref.read(authNotifierProvider).logout();
                    }
                  },
                  icon: const Icon(
                    LucideIcons.logOut,
                    size: 20,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Hero Summary Glass Card
            booksAsync.when(
              loading: () => const LoadingStateView(itemCount: 2),
              error: (err, _) => ErrorStateView(
                message: err.toString(),
                onRetry: () => ref.read(libraryActionsProvider).refreshAll(),
              ),
              data: (books) {
                final totalAvailable = books.fold<int>(
                  0,
                  (sum, b) => sum + b.availableCopies,
                );

                return loansAsync.when(
                  loading: () => const LoadingStateView(itemCount: 2),
                  error: (err, _) => ErrorStateView(
                    message: err.toString(),
                    onRetry: () => ref.read(libraryActionsProvider).refreshAll(),
                  ),
                  data: (loans) {
                    final now = DateTime.now();
                    final activeLoans =
                        loans.where((l) => !l.loan.isReturned).toList();
                    final overdueLoans = activeLoans.where((l) {
                      return rules.calculateOverdueDays(
                            borrowedAt: l.loan.borrowedAt,
                            checkDate: now,
                          ) >
                          0;
                    }).toList();

                    final runningOverdueFine = overdueLoans.fold<int>(
                      0,
                      (sum, l) =>
                          sum +
                          rules.calculateFine(
                            borrowedAt: l.loan.borrowedAt,
                            returnDate: now,
                          ),
                    );
                    final unpaidReturnedFine = loans
                        .where(
                          (l) =>
                              l.loan.isReturned &&
                              l.loan.fineAmount > 0 &&
                              !l.loan.finePaid,
                        )
                        .fold<int>(0, (sum, l) => sum + l.loan.fineAmount);
                    final collectedFine = loans
                        .where(
                          (l) =>
                              l.loan.isReturned &&
                              l.loan.fineAmount > 0 &&
                              l.loan.finePaid,
                        )
                        .fold<int>(0, (sum, l) => sum + l.loan.fineAmount);
                    final totalOutstandingFine =
                        runningOverdueFine + unpaidReturnedFine;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GlassCard(
                          frosted: true,
                          borderRadius: 22,
                          padding: EdgeInsets.zero,
                          child: Stack(
                            children: [
                              const Positioned(
                                top: 0,
                                right: 0,
                                child: HeroCornerAccent(size: 76),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Ringkasan Perpustakaan',
                                      style: AppTypography.sectionTitle(),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${books.length} judul tercatat dalam katalog',
                                      style: AppTypography.caption(),
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      children: [
                                        _HeroStatBox(
                                          value: '$totalAvailable',
                                          label: 'Tersedia',
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 10),
                                        _HeroStatBox(
                                          value: '${activeLoans.length}',
                                          label: 'Dipinjam',
                                          color: AppColors.deepNavy,
                                        ),
                                        const SizedBox(width: 10),
                                        _HeroStatBox(
                                          value: '${overdueLoans.length}',
                                          label: 'Terlambat',
                                          color: overdueLoans.isNotEmpty
                                              ? AppColors.danger
                                              : AppColors.success,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Overview Jumlah Denda + Tombol Laporan
                        GlassCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Ringkasan Denda',
                                      style: AppTypography.sectionTitle(),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => context.push('/reports'),
                                    icon: const Icon(
                                      LucideIcons.barChart3,
                                      size: 15,
                                    ),
                                    label: const Text('Laporan'),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 34),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: totalOutstandingFine > 0
                                            ? AppColors.dangerBg
                                            : AppColors.canvasBase,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Belum Lunas',
                                            style: AppTypography.caption(),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            ReminderFormatter.formatRupiah(
                                              totalOutstandingFine,
                                            ),
                                            style: AppTypography.monoData(
                                              color: totalOutstandingFine > 0
                                                  ? AppColors.danger
                                                  : AppColors.inkPrimary,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.successBg,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Terkumpul',
                                            style: AppTypography.caption(),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            ReminderFormatter.formatRupiah(
                                              collectedFine,
                                            ),
                                            style: AppTypography.monoData(
                                              color: AppColors.success,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Section: Perlu Perhatian (Overdue)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Perlu Perhatian',
                                style: AppTypography.sectionTitle(),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (runningOverdueFine > 0) ...[
                              const SizedBox(width: 8),
                              Text(
                                'Denda ${ReminderFormatter.formatRupiah(runningOverdueFine)}',
                                style: AppTypography.monoData(
                                  color: AppColors.danger,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),

                        if (overdueLoans.isEmpty)
                          GlassCard(
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.successBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    LucideIcons.circleCheck,
                                    color: AppColors.success,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Semua pinjaman tepat waktu',
                                        style: AppTypography.cardTitle(),
                                      ),
                                      Text(
                                        'Tidak ada buku yang melewati batas 7 hari.',
                                        style: AppTypography.caption(),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...overdueLoans.take(3).map(
                                (detail) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _OverdueQuickCard(detail: detail),
                                ),
                              ),

                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Aktivitas Terbaru',
                                style: AppTypography.sectionTitle(),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.go('/loans'),
                              child: const Text('Lihat semua'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (loans.isEmpty)
                          const EmptyStateView(
                            title: 'Belum ada transaksi',
                            message:
                                'Mulai catat peminjaman pertama lewat tombol Pinjam di kanan atas.',
                          )
                        else
                          ...loans.take(3).map(
                                (detail) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _RecentActivityTile(detail: detail),
                                ),
                              ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStatBox extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _HeroStatBox({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: AppTypography.monoData(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(label, style: AppTypography.caption()),
          ],
        ),
      ),
    );
  }
}

class _OverdueQuickCard extends ConsumerWidget {
  final LoanDetail detail;

  const _OverdueQuickCard({required this.detail});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(loanRulesProvider);
    final now = DateTime.now();
    final overdueDays = rules.calculateOverdueDays(
      borrowedAt: detail.loan.borrowedAt,
      checkDate: now,
    );
    final fine = rules.calculateFine(
      borrowedAt: detail.loan.borrowedAt,
      returnDate: now,
    );

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCoverTile(
                seed: detail.bookIsbn,
                coverPath: detail.bookCoverPath,
                width: 40,
                height: 50,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            detail.bookTitle,
                            style: AppTypography.cardTitle(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(
                          label: 'Telat $overdueDays hari',
                          tone: BadgeTone.danger,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${detail.memberName} · ${detail.memberNumber}',
                      style: AppTypography.caption(),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Denda sementara ${ReminderFormatter.formatRupiah(fine)}',
                      style: AppTypography.monoData(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final allLoans = ref.read(loansProvider).valueOrNull ?? [];
                    final memberLoans = allLoans
                        .where((l) => l.loan.memberId == detail.loan.memberId)
                        .toList();
                    ShareService.sendMemberWhatsappReminder(
                      memberName: detail.memberName,
                      whatsappNumber: detail.memberWhatsapp,
                      memberLoans: memberLoans,
                      rules: rules,
                    );
                  },
                  icon: const Icon(LucideIcons.send, size: 15),
                  label: const Text('Ingatkan WA'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => showReturnLoanDialog(
                    context: context,
                    ref: ref,
                    detail: detail,
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                  ),
                  child: const Text('Kembalikan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentActivityTile extends StatelessWidget {
  final LoanDetail detail;

  const _RecentActivityTile({required this.detail});

  @override
  Widget build(BuildContext context) {
    final isReturned = detail.loan.isReturned;
    final dateText = DateFormat('d MMM', 'id_ID').format(
      isReturned ? detail.loan.returnedAt! : detail.loan.borrowedAt,
    );

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isReturned ? AppColors.successBg : AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isReturned ? LucideIcons.check : LucideIcons.bookMarked,
              size: 18,
              color: isReturned ? AppColors.success : AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  detail.bookTitle,
                  style: AppTypography.cardTitle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${detail.memberName} · ${isReturned ? 'Dikembalikan' : 'Dipinjam'} $dateText',
                  style: AppTypography.caption(),
                ),
              ],
            ),
          ),
          StatusBadge(
            label: isReturned ? 'Selesai' : 'Aktif',
            tone: isReturned ? BadgeTone.success : BadgeTone.info,
            showDot: false,
          ),
        ],
      ),
    );
  }
}
