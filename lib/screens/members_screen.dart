import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../logic/reminder_formatter.dart';
import '../models/member.dart';
import '../providers/library_providers.dart';
import '../services/member_excel_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/arkhio_patterns.dart';
import '../widgets/glass_card.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class MembersScreen extends ConsumerStatefulWidget {
  const MembersScreen({super.key});

  @override
  ConsumerState<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends ConsumerState<MembersScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openImportExcelSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Import Anggota via Excel', style: AppTypography.sectionTitle()),
              const SizedBox(height: 6),
              Text(
                'Unduh template Excel (.xlsx) dengan kolom Nama, NIM, dan No WhatsApp, lalu unggah kembali untuk menambahkan banyak anggota sekaligus.',
                style: AppTypography.caption(),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    try {
                      await MemberExcelService.shareTemplate();
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Gagal membuat template: $e')),
                      );
                    }
                  },
                  icon: const Icon(LucideIcons.download, size: 17),
                  label: const Text('Unduh Template Excel (.xlsx)'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    try {
                      final result = await MemberExcelService.pickAndImport(
                        ref.read(memberServiceProvider),
                      );
                      if (result == null || !mounted) return;
                      ref.read(libraryActionsProvider).refreshAll();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Import selesai: ${result.inserted} ditambahkan, ${result.skippedDuplicate} duplikat dilewati${result.invalidRows > 0 ? ', ${result.invalidRows} baris tidak valid' : ''}.',
                          ),
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Gagal import Excel: $e')),
                      );
                    }
                  },
                  icon: const Icon(LucideIcons.fileSpreadsheet, size: 17),
                  label: const Text('Unggah File Excel (.xlsx)'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(filteredMembersProvider);
    final query = ref.watch(memberSearchQueryProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 76),
        child: FloatingActionButton.extended(
          onPressed: () => context.push('/members/new'),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          icon: const Icon(LucideIcons.userPlus, size: 18),
          label: const Text('Tambah Anggota'),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Data Anggota', style: AppTypography.pageTitle()),
                        Text(
                          'Pantau kuota pinjaman dan status denda',
                          style: AppTypography.caption(),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _openImportExcelSheet,
                    icon: const Icon(LucideIcons.fileSpreadsheet, size: 16),
                    label: const Text('Import'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GlassCard(
                frosted: true,
                borderRadius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.search,
                      size: 18,
                      color: AppColors.inkMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) =>
                            ref.read(memberSearchQueryProvider.notifier).state =
                                val,
                        decoration: InputDecoration(
                          hintText: 'Cari nama atau NIM...',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                          suffixIcon: query.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(LucideIcons.x, size: 16),
                                  onPressed: () {
                                    _searchController.clear();
                                    ref
                                        .read(
                                          memberSearchQueryProvider.notifier,
                                        )
                                        .state = '';
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            Expanded(
              child: membersAsync.when(
                loading: () => const LoadingStateView(),
                error: (err, _) => ErrorStateView(
                  message: err.toString(),
                  onRetry: () => ref.read(libraryActionsProvider).refreshAll(),
                ),
                data: (members) {
                  if (members.isEmpty) {
                    return EmptyStateView(
                      title: query.isEmpty
                          ? 'Belum ada anggota'
                          : 'Anggota tidak ditemukan',
                      message: query.isEmpty
                          ? 'Tambahkan data anggota secara manual, scan KTM, atau import Excel.'
                          : 'Tidak ada anggota yang cocok dengan "$query".',
                      actionLabel: query.isEmpty ? 'Tambah Anggota' : null,
                      onAction: query.isEmpty
                          ? () => context.push('/members/new')
                          : null,
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async =>
                        ref.read(libraryActionsProvider).refreshAll(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 150),
                      itemCount: members.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _MemberCard(summary: members[index]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  final MemberSummary summary;

  const _MemberCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: () => context.push('/members/${summary.member.id}'),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          MemberGeoAvatar(
            name: summary.member.name,
            seed: summary.member.memberNumber,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(summary.member.name, style: AppTypography.cardTitle()),
                const SizedBox(height: 2),
                Text(
                  'NIM ${summary.member.memberNumber}',
                  style: AppTypography.monoData(color: AppColors.inkMuted),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (summary.member.isManager)
                      const StatusBadge(
                        label: 'Pengelola',
                        tone: BadgeTone.success,
                        showDot: false,
                      ),
                    StatusBadge(
                      label: '${summary.activeLoansCount}/3 buku aktif',
                      tone: summary.activeLoansCount >= 3
                          ? BadgeTone.warning
                          : BadgeTone.info,
                      showDot: false,
                    ),
                    if (summary.hasUnpaidFine)
                      StatusBadge(
                        label:
                            'Denda ${ReminderFormatter.formatRupiah(summary.unpaidFine)}',
                        tone: BadgeTone.danger,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(
            LucideIcons.chevronRight,
            size: 18,
            color: AppColors.inkMuted,
          ),
        ],
      ),
    );
  }
}
