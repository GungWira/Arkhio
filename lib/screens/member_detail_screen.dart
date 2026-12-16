import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../logic/reminder_formatter.dart';
import '../providers/auth_provider.dart';
import '../providers/library_providers.dart';
import '../services/share_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/arkhio_patterns.dart';
import '../widgets/glass_card.dart';
import '../widgets/mesh_background.dart';
import '../widgets/return_loan_dialog.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class MemberDetailScreen extends ConsumerWidget {
  final int memberId;

  const MemberDetailScreen({super.key, required this.memberId});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String name,
    String? adminEmail,
  ) async {
    final activeEmail = ref.read(authNotifierProvider).state.email;
    if (adminEmail != null &&
        activeEmail != null &&
        adminEmail.trim().toLowerCase() == activeEmail.trim().toLowerCase()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun pengelola yang sedang dipakai login tidak dapat dihapus.'),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Hapus anggota?', style: AppTypography.sectionTitle()),
        content: Text(
          adminEmail != null
              ? 'Data pengelola "$name", akses login ($adminEmail), dan riwayat pinjamannya yang sudah lunas akan dihapus.'
              : 'Data anggota "$name" dan riwayat pinjamannya yang sudah lunas akan dihapus.',
          style: AppTypography.body(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(libraryActionsProvider).deleteMember(memberId);
      if (adminEmail != null && adminEmail.isNotEmpty) {
        await ref.read(authServiceProvider).removeAdminAccount(adminEmail);
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anggota berhasil dihapus.')),
      );
      context.pop();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memberAsync = ref.watch(memberDetailProvider(memberId));
    final loansAsync = ref.watch(memberLoansProvider(memberId));
    final rules = ref.watch(loanRulesProvider);

    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Detail Anggota'),
          actions: [
            memberAsync.maybeWhen(
              data: (summary) {
                if (summary == null) return const SizedBox.shrink();
                return Row(
                  children: [
                    IconButton(
                      tooltip: 'Edit Anggota',
                      icon: const Icon(LucideIcons.pencil, size: 20),
                      onPressed: () => context.push('/members/$memberId/edit'),
                    ),
                    IconButton(
                      tooltip: 'Hapus Anggota',
                      icon: const Icon(
                        LucideIcons.trash2,
                        size: 20,
                        color: AppColors.danger,
                      ),
                      onPressed: () => _confirmDelete(
                        context,
                        ref,
                        summary.member.name,
                        summary.member.adminEmail,
                      ),
                    ),
                  ],
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
        body: memberAsync.when(
          loading: () => const LoadingStateView(itemCount: 3),
          error: (err, _) => ErrorStateView(
            message: err.toString(),
            onRetry: () => ref.invalidate(memberDetailProvider(memberId)),
          ),
          data: (summary) {
            if (summary == null) {
              return const EmptyStateView(
                title: 'Anggota tidak ditemukan',
                message: 'Data anggota ini mungkin sudah dihapus.',
              );
            }

            final ktmPath = summary.member.ktmPhotoPath;
            final hasKtm = ktmPath != null &&
                ktmPath.isNotEmpty &&
                File(ktmPath).existsSync();

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: [
                GlassCard(
                  frosted: true,
                  borderRadius: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          MemberGeoAvatar(
                            name: summary.member.name,
                            seed: summary.member.memberNumber,
                            size: 58,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  summary.member.name,
                                  style: AppTypography.pageTitle()
                                      .copyWith(fontSize: 20),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'NIM ${summary.member.memberNumber}',
                                  style: AppTypography.monoData(),
                                ),
                                if (summary.member.whatsapp != null &&
                                    summary.member.whatsapp!.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'WA +${summary.member.whatsapp}',
                                    style: AppTypography.monoData(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                                if (summary.member.isManager &&
                                    summary.member.adminEmail != null &&
                                    summary.member.adminEmail!.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    summary.member.adminEmail!,
                                    style: AppTypography.caption(
                                      color: AppColors.deepNavy,
                                    ).copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge(
                            label: summary.member.role.label,
                            tone: summary.member.isManager
                                ? BadgeTone.success
                                : BadgeTone.info,
                            showDot: false,
                          ),
                          StatusBadge(
                            label: '${summary.activeLoansCount}/3 buku aktif',
                            tone: summary.activeLoansCount >= 3
                                ? BadgeTone.warning
                                : BadgeTone.info,
                            showDot: false,
                          ),
                          StatusBadge(
                            label: summary.hasUnpaidFine
                                ? 'Denda ${ReminderFormatter.formatRupiah(summary.unpaidFine)}'
                                : 'Bebas denda',
                            tone: summary.hasUnpaidFine
                                ? BadgeTone.danger
                                : BadgeTone.success,
                          ),
                        ],
                      ),
                      if (hasKtm) ...[
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(
                            File(ktmPath),
                            height: 150,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                if (summary.hasUnpaidFine) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () async {
                      await ref
                          .read(libraryActionsProvider)
                          .markAllMemberFinesPaid(memberId);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Semua denda anggota ini sudah lunas.'),
                        ),
                      );
                    },
                    icon: const Icon(LucideIcons.circleCheck, size: 18),
                    label: Text(
                      'Lunasi Denda (${ReminderFormatter.formatRupiah(summary.unpaidFine)})',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.success,
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            context.push('/loans/new?memberId=$memberId'),
                        icon: const Icon(LucideIcons.bookPlus, size: 17),
                        label: const Text('Pinjam Buku'),
                      ),
                    ),
                    if (summary.activeLoansCount > 0 ||
                        summary.hasUnpaidFine) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            final loans = loansAsync.valueOrNull ?? [];
                            ShareService.sendMemberWhatsappReminder(
                              memberName: summary.member.name,
                              whatsappNumber: summary.member.whatsapp,
                              memberLoans: loans,
                              rules: rules,
                            );
                          },
                          icon: const Icon(LucideIcons.send, size: 16),
                          label: const Text('Ingatkan WA'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.deepNavy,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 22),
                Text('Riwayat Pinjaman', style: AppTypography.sectionTitle()),
                const SizedBox(height: 10),
                loansAsync.when(
                  loading: () => const LoadingStateView(itemCount: 2),
                  error: (err, _) => ErrorStateView(
                    message: err.toString(),
                    onRetry: () => ref.invalidate(memberLoansProvider(memberId)),
                  ),
                  data: (loans) {
                    if (loans.isEmpty) {
                      return const EmptyStateView(
                        title: 'Belum ada pinjaman',
                        message:
                            'Riwayat peminjaman anggota ini akan muncul di sini.',
                      );
                    }
                    return Column(
                      children: loans.map((detail) {
                        final isReturned = detail.loan.isReturned;
                        final dueStr = DateFormat('d MMM yyyy', 'id_ID')
                            .format(detail.loan.dueDate);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                BookCoverTile(
                                  seed: detail.bookIsbn,
                                  coverPath: detail.bookCoverPath,
                                  width: 38,
                                  height: 48,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        detail.bookTitle,
                                        style: AppTypography.cardTitle(),
                                      ),
                                      Text(
                                        'Jatuh tempo $dueStr',
                                        style: AppTypography.caption(),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!isReturned)
                                  FilledButton(
                                    onPressed: () => showReturnLoanDialog(
                                      context: context,
                                      ref: ref,
                                      detail: detail,
                                    ),
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(0, 36),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                    child: const Text('Kembalikan'),
                                  )
                                else
                                  StatusBadge(
                                    label: detail.loan.fineAmount > 0 &&
                                            !detail.loan.finePaid
                                        ? 'Denda'
                                        : 'Selesai',
                                    tone: detail.loan.fineAmount > 0 &&
                                            !detail.loan.finePaid
                                        ? BadgeTone.danger
                                        : BadgeTone.success,
                                    showDot: false,
                                  ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
