import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../providers/library_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/arkhio_patterns.dart';
import '../widgets/glass_card.dart';
import '../widgets/mesh_background.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class BookDetailScreen extends ConsumerWidget {
  final int bookId;

  const BookDetailScreen({super.key, required this.bookId});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Hapus buku?', style: AppTypography.sectionTitle()),
        content: Text(
          'Buku "$title" dan riwayat pinjamannya yang sudah selesai akan dihapus permanen.',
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
      await ref.read(libraryActionsProvider).deleteBook(bookId);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Buku berhasil dihapus.')),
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
    final bookAsync = ref.watch(bookDetailProvider(bookId));
    final loansAsync = ref.watch(bookLoansProvider(bookId));

    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Detail Buku'),
          actions: [
            bookAsync.maybeWhen(
              data: (item) {
                if (item == null) return const SizedBox.shrink();
                return Row(
                  children: [
                    IconButton(
                      tooltip: 'Edit Buku',
                      icon: const Icon(LucideIcons.pencil, size: 20),
                      onPressed: () => context.push('/books/$bookId/edit'),
                    ),
                    IconButton(
                      tooltip: 'Hapus Buku',
                      icon: const Icon(
                        LucideIcons.trash2,
                        size: 20,
                        color: AppColors.danger,
                      ),
                      onPressed: () =>
                          _confirmDelete(context, ref, item.book.title),
                    ),
                  ],
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
        body: bookAsync.when(
          loading: () => const LoadingStateView(itemCount: 3),
          error: (err, _) => ErrorStateView(
            message: err.toString(),
            onRetry: () => ref.invalidate(bookDetailProvider(bookId)),
          ),
          data: (item) {
            if (item == null) {
              return const EmptyStateView(
                title: 'Buku tidak ditemukan',
                message: 'Data buku ini mungkin sudah dihapus.',
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: [
                GlassCard(
                  frosted: true,
                  borderRadius: 22,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BookCoverTile(
                        seed: item.book.isbn,
                        coverPath: item.book.coverPath,
                        width: 68,
                        height: 88,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatusBadge(
                              label: item.isAvailable
                                  ? 'Tersedia ${item.availableCopies}/${item.book.totalCopies}'
                                  : 'Dipinjam Semua (0/${item.book.totalCopies})',
                              tone: item.isAvailable
                                  ? BadgeTone.success
                                  : BadgeTone.danger,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.book.title,
                              style: AppTypography.pageTitle().copyWith(fontSize: 20),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.book.author,
                              style: AppTypography.body(),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'ISBN ${item.book.isbn}',
                              style: AppTypography.monoData(
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: item.isAvailable
                      ? () => context.push('/loans/new?bookId=$bookId')
                      : null,
                  icon: const Icon(LucideIcons.bookPlus, size: 18),
                  label: Text(
                    item.isAvailable
                        ? 'Pinjam Buku Ini'
                        : 'Semua Eksemplar Sedang Dipinjam',
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Riwayat Peminjaman Buku',
                  style: AppTypography.sectionTitle(),
                ),
                const SizedBox(height: 10),
                loansAsync.when(
                  loading: () => const LoadingStateView(itemCount: 2),
                  error: (err, _) => ErrorStateView(
                    message: err.toString(),
                    onRetry: () => ref.invalidate(bookLoansProvider(bookId)),
                  ),
                  data: (loans) {
                    if (loans.isEmpty) {
                      return const EmptyStateView(
                        title: 'Belum pernah dipinjam',
                        message:
                            'Riwayat peminjaman untuk buku ini akan muncul di sini.',
                      );
                    }
                    return Column(
                      children: loans.map((detail) {
                        final isReturned = detail.loan.isReturned;
                        final borrowStr = DateFormat('d MMM yyyy', 'id_ID')
                            .format(detail.loan.borrowedAt);
                        final dueStr = DateFormat('d MMM yyyy', 'id_ID')
                            .format(detail.loan.dueDate);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                MemberGeoAvatar(
                                  name: detail.memberName,
                                  seed: detail.memberNumber,
                                  size: 40,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        detail.memberName,
                                        style: AppTypography.cardTitle(),
                                      ),
                                      Text(
                                        'Pinjam $borrowStr · Tempo $dueStr',
                                        style: AppTypography.caption(),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusBadge(
                                  label: isReturned ? 'Selesai' : 'Dipinjam',
                                  tone: isReturned
                                      ? BadgeTone.success
                                      : BadgeTone.info,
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
