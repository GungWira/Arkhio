import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/book.dart';
import '../providers/library_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/arkhio_patterns.dart';
import '../widgets/glass_card.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class BooksScreen extends ConsumerStatefulWidget {
  const BooksScreen({super.key});

  @override
  ConsumerState<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends ConsumerState<BooksScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _scanIsbnToSearch() async {
    final scanned = await context.push<String>('/scanner');
    if (scanned == null || scanned.trim().isEmpty || !mounted) return;
    _searchController.text = scanned;
    ref.read(bookSearchQueryProvider.notifier).state = scanned;
  }

  @override
  Widget build(BuildContext context) {
    final filteredAsync = ref.watch(filteredBooksProvider);
    final filter = ref.watch(bookAvailabilityFilterProvider);
    final query = ref.watch(bookSearchQueryProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 76),
        child: FloatingActionButton.extended(
          onPressed: () => context.push('/books/new'),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          icon: const Icon(LucideIcons.plus, size: 18),
          label: const Text('Tambah Buku'),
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
                        Text('Katalog Buku', style: AppTypography.pageTitle()),
                        Text(
                          'Cari judul, penulis, atau pindai ISBN',
                          style: AppTypography.caption(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Search bar + Scan ISBN
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GlassCard(
                frosted: true,
                borderRadius: 16,
                padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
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
                            ref.read(bookSearchQueryProvider.notifier).state =
                                val,
                        decoration: InputDecoration(
                          hintText: 'Cari judul, penulis, atau ISBN...',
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
                                        .read(bookSearchQueryProvider.notifier)
                                        .state = '';
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _scanIsbnToSearch,
                      icon: const Icon(LucideIcons.scanBarcode, size: 15),
                      label: const Text('ISBN'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.deepNavy,
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _FilterChipButton(
                    label: 'Semua',
                    selected: filter == BookAvailabilityFilter.all,
                    onTap: () => ref
                        .read(bookAvailabilityFilterProvider.notifier)
                        .state = BookAvailabilityFilter.all,
                  ),
                  const SizedBox(width: 8),
                  _FilterChipButton(
                    label: 'Tersedia',
                    selected: filter == BookAvailabilityFilter.available,
                    onTap: () => ref
                        .read(bookAvailabilityFilterProvider.notifier)
                        .state = BookAvailabilityFilter.available,
                  ),
                  const SizedBox(width: 8),
                  _FilterChipButton(
                    label: 'Dipinjam Semua',
                    selected: filter == BookAvailabilityFilter.unavailable,
                    onTap: () => ref
                        .read(bookAvailabilityFilterProvider.notifier)
                        .state = BookAvailabilityFilter.unavailable,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Book List
            Expanded(
              child: filteredAsync.when(
                loading: () => const LoadingStateView(),
                error: (err, _) => ErrorStateView(
                  message: err.toString(),
                  onRetry: () => ref.read(libraryActionsProvider).refreshAll(),
                ),
                data: (books) {
                  if (books.isEmpty) {
                    return EmptyStateView(
                      title: query.isEmpty
                          ? 'Belum ada buku di rak'
                          : 'Buku tidak ditemukan',
                      message: query.isEmpty
                          ? 'Tambah buku pertama, scan barcode ISBN, atau scan teks cover.'
                          : 'Tidak ada buku yang cocok dengan "$query".',
                      actionLabel: query.isEmpty ? 'Tambah Buku' : null,
                      onAction: query.isEmpty
                          ? () => context.push('/books/new')
                          : null,
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async =>
                        ref.read(libraryActionsProvider).refreshAll(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 150),
                      itemCount: books.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = books[index];
                        return _BookCard(item: item);
                      },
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

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.deepNavy
              : Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.deepNavy : AppColors.glassLine,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption(
            color: selected ? Colors.white : AppColors.inkSecondary,
          ).copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _BookCard extends StatelessWidget {
  final BookWithAvailability item;

  const _BookCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final available = item.availableCopies;
    final total = item.book.totalCopies;

    return GlassCard(
      onTap: () => context.push('/books/${item.book.id}'),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          BookCoverTile(
            seed: item.book.isbn,
            coverPath: item.book.coverPath,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.book.title,
                        style: AppTypography.cardTitle(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: available > 0
                          ? 'Tersedia $available/$total'
                          : 'Habis 0/$total',
                      tone: available > 0
                          ? BadgeTone.success
                          : BadgeTone.danger,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  item.book.author,
                  style: AppTypography.caption(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  'ISBN ${item.book.isbn}',
                  style: AppTypography.monoData(color: AppColors.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
