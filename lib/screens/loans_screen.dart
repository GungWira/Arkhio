import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../logic/reminder_formatter.dart';
import '../models/loan.dart';
import '../providers/library_providers.dart';
import '../services/share_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/arkhio_patterns.dart';
import '../widgets/glass_card.dart';
import '../widgets/return_loan_dialog.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

enum _LoanTab { active, overdue, completed }

class LoansScreen extends ConsumerStatefulWidget {
  const LoansScreen({super.key});

  @override
  ConsumerState<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends ConsumerState<LoansScreen> {
  _LoanTab _selectedTab = _LoanTab.active;

  @override
  Widget build(BuildContext context) {
    final loansAsync = ref.watch(loansProvider);
    final rules = ref.watch(loanRulesProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 76),
        child: FloatingActionButton.extended(
          onPressed: () => context.push('/loans/new'),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          icon: const Icon(LucideIcons.plus, size: 18),
          label: const Text('Pinjam Buku'),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: loansAsync.when(
          loading: () => const LoadingStateView(),
          error: (err, _) => ErrorStateView(
            message: err.toString(),
            onRetry: () => ref.read(libraryActionsProvider).refreshAll(),
          ),
          data: (loans) {
            final now = DateTime.now();
            final active = loans.where((l) => !l.loan.isReturned).toList();
            final overdue = active.where((l) {
              return rules.calculateOverdueDays(
                    borrowedAt: l.loan.borrowedAt,
                    checkDate: now,
                  ) >
                  0;
            }).toList();
            final completed = loans.where((l) => l.loan.isReturned).toList();

            final visibleList = switch (_selectedTab) {
              _LoanTab.active => active,
              _LoanTab.overdue => overdue,
              _LoanTab.completed => completed,
            };

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pinjaman & Denda', style: AppTypography.pageTitle()),
                      Text(
                        'Maks 3 buku · 7 hari · Denda Rp1.000/hari (maks Rp20.000)',
                        style: AppTypography.caption(),
                      ),
                    ],
                  ),
                ),

                // Segmented Control
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GlassCard(
                    frosted: true,
                    borderRadius: 16,
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        _SegmentButton(
                          label: 'Aktif (${active.length})',
                          selected: _selectedTab == _LoanTab.active,
                          onTap: () =>
                              setState(() => _selectedTab = _LoanTab.active),
                        ),
                        _SegmentButton(
                          label: 'Terlambat (${overdue.length})',
                          selected: _selectedTab == _LoanTab.overdue,
                          isDanger: overdue.isNotEmpty,
                          onTap: () =>
                              setState(() => _selectedTab = _LoanTab.overdue),
                        ),
                        _SegmentButton(
                          label: 'Selesai (${completed.length})',
                          selected: _selectedTab == _LoanTab.completed,
                          onTap: () =>
                              setState(() => _selectedTab = _LoanTab.completed),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Expanded(
                  child: visibleList.isEmpty
                      ? EmptyStateView(
                          title: switch (_selectedTab) {
                            _LoanTab.active => 'Tidak ada pinjaman aktif',
                            _LoanTab.overdue => 'Tidak ada pinjaman terlambat',
                            _LoanTab.completed => 'Belum ada riwayat selesai',
                          },
                          message: switch (_selectedTab) {
                            _LoanTab.active =>
                                'Catat peminjaman baru lewat tombol Pinjam Buku.',
                            _LoanTab.overdue =>
                                'Semua peminjaman masih dalam batas waktu 7 hari.',
                            _LoanTab.completed =>
                                'Buku yang sudah dikembalikan akan tampil di sini.',
                          },
                        )
                      : RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: () async =>
                              ref.read(libraryActionsProvider).refreshAll(),
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 150),
                            itemCount: visibleList.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              return _LoanCard(detail: visibleList[index]);
                            },
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDanger;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    this.isDanger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? AppColors.deepNavy : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption(
              color: selected
                  ? Colors.white
                  : isDanger
                      ? AppColors.danger
                      : AppColors.inkSecondary,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _LoanCard extends ConsumerWidget {
  final LoanDetail detail;

  const _LoanCard({required this.detail});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(loanRulesProvider);
    final now = DateTime.now();
    final isReturned = detail.loan.isReturned;
    final borrowStr = DateFormat('d MMM', 'id_ID').format(detail.loan.borrowedAt);
    final dueStr = DateFormat('d MMM', 'id_ID').format(detail.loan.dueDate);

    final overdueDays = isReturned
        ? rules.calculateOverdueDays(
            borrowedAt: detail.loan.borrowedAt,
            checkDate: detail.loan.returnedAt!,
          )
        : rules.calculateOverdueDays(
            borrowedAt: detail.loan.borrowedAt,
            checkDate: now,
          );

    final remainingDays = rules.calculateRemainingDays(
      dueDate: detail.loan.dueDate,
      checkDate: now,
    );

    final effectiveFine = isReturned
        ? detail.loan.fineAmount
        : rules.calculateFine(
            borrowedAt: detail.loan.borrowedAt,
            returnDate: now,
          );

    final StatusBadge badge;
    if (isReturned) {
      if (detail.loan.fineAmount > 0 && !detail.loan.finePaid) {
        badge = StatusBadge(
          label: 'Denda ${ReminderFormatter.formatRupiah(detail.loan.fineAmount)}',
          tone: BadgeTone.danger,
        );
      } else {
        badge = const StatusBadge(label: 'Selesai', tone: BadgeTone.success);
      }
    } else if (overdueDays > 0) {
      badge = StatusBadge(
        label: 'Telat $overdueDays hari',
        tone: BadgeTone.danger,
      );
    } else if (remainingDays <= 1) {
      badge = StatusBadge(
        label: remainingDays == 0 ? 'Jatuh tempo hari ini' : 'Sisa 1 hari',
        tone: BadgeTone.warning,
      );
    } else {
      badge = StatusBadge(
        label: 'Sisa $remainingDays hari',
        tone: BadgeTone.info,
      );
    }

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
                width: 42,
                height: 52,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            detail.bookTitle,
                            style: AppTypography.cardTitle(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        badge,
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${detail.memberName} · ${detail.memberNumber}',
                      style: AppTypography.caption(),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pinjam $borrowStr · Jatuh tempo $dueStr',
                      style: AppTypography.monoData(color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (effectiveFine > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: (isReturned && detail.loan.finePaid)
                    ? AppColors.successBg
                    : AppColors.dangerBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isReturned
                        ? (detail.loan.finePaid
                            ? 'Denda sudah lunas'
                            : 'Denda belum lunas')
                        : 'Denda berjalan',
                    style: AppTypography.caption(
                      color: (isReturned && detail.loan.finePaid)
                          ? AppColors.success
                          : AppColors.danger,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    ReminderFormatter.formatRupiah(effectiveFine),
                    style: AppTypography.monoData(
                      color: (isReturned && detail.loan.finePaid)
                          ? AppColors.success
                          : AppColors.danger,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!isReturned) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (overdueDays > 0) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final allLoans =
                            ref.read(loansProvider).valueOrNull ?? [];
                        final memberLoans = allLoans
                            .where(
                              (l) => l.loan.memberId == detail.loan.memberId,
                            )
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
                ],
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
          ] else if (detail.loan.fineAmount > 0 && !detail.loan.finePaid) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  await ref.read(libraryActionsProvider).markFinePaid(
                        loanId: detail.loan.id!,
                        memberId: detail.loan.memberId,
                      );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Denda ditandai lunas.')),
                  );
                },
                icon: const Icon(LucideIcons.circleCheck, size: 16),
                label: const Text('Lunasi Denda'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.success,
                  minimumSize: const Size(0, 40),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
