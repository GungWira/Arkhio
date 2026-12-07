import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../logic/reminder_formatter.dart';
import '../providers/library_providers.dart';
import '../services/report_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/glass_card.dart';
import '../widgets/mesh_background.dart';
import '../widgets/state_views.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.monthly;
  bool _isExporting = false;

  Future<void> _export(ReportSummary summary, {required bool asPdf}) async {
    setState(() => _isExporting = true);
    try {
      final rules = ref.read(loanRulesProvider);
      if (asPdf) {
        await ReportService.exportPdf(summary: summary, rules: rules);
      } else {
        await ReportService.exportExcel(summary: summary, rules: rules);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengekspor laporan: $e')),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loansAsync = ref.watch(loansProvider);
    final rules = ref.watch(loanRulesProvider);

    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Laporan & Ekspor')),
        body: loansAsync.when(
          loading: () => const LoadingStateView(itemCount: 3),
          error: (err, _) => ErrorStateView(
            message: err.toString(),
            onRetry: () => ref.read(libraryActionsProvider).refreshAll(),
          ),
          data: (allLoans) {
            final summary = ReportService.buildSummary(
              period: _period,
              allLoans: allLoans,
              rules: rules,
            );

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: [
                // Period selector
                GlassCard(
                  frosted: true,
                  borderRadius: 16,
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: ReportPeriod.values.map((period) {
                      final selected = period == _period;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _period = period),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.deepNavy
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              period.label,
                              textAlign: TextAlign.center,
                              style: AppTypography.caption(
                                color: selected
                                    ? Colors.white
                                    : AppColors.inkSecondary,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),

                // Export Actions
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isExporting
                            ? null
                            : () => _export(summary, asPdf: false),
                        icon: const Icon(LucideIcons.fileSpreadsheet, size: 17),
                        label: const Text('Export Excel'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.success,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isExporting
                            ? null
                            : () => _export(summary, asPdf: true),
                        icon: const Icon(LucideIcons.fileText, size: 17),
                        label: const Text('Export PDF'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // KPI Grid
                Text(
                  'Kinerja Pengelolaan (${_period.subtitle})',
                  style: AppTypography.sectionTitle(),
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.65,
                  children: [
                    _KpiCard(
                      label: 'Total Dipinjam',
                      value: '${summary.totalBorrowed}',
                      color: AppColors.primary,
                    ),
                    _KpiCard(
                      label: 'Dikembalikan',
                      value: '${summary.totalReturned}',
                      color: AppColors.success,
                    ),
                    _KpiCard(
                      label: 'Masih Aktif',
                      value: '${summary.totalActive}',
                      color: AppColors.deepNavy,
                    ),
                    _KpiCard(
                      label: 'Terlambat',
                      value: '${summary.totalOverdue}',
                      color: summary.totalOverdue > 0
                          ? AppColors.danger
                          : AppColors.success,
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Fine Summary Card
                GlassCard(
                  frosted: true,
                  borderRadius: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Rekap Denda', style: AppTypography.sectionTitle()),
                      const SizedBox(height: 12),
                      _FineRow(
                        label: 'Denda Terkumpul (Lunas)',
                        amount: summary.collectedFines,
                        color: AppColors.success,
                      ),
                      const SizedBox(height: 8),
                      _FineRow(
                        label: 'Denda Belum Lunas',
                        amount: summary.unpaidReturnedFines,
                        color: AppColors.warning,
                      ),
                      const SizedBox(height: 8),
                      _FineRow(
                        label: 'Estimasi Denda Berjalan',
                        amount: summary.runningOverdueFines,
                        color: AppColors.danger,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Top Books
                Text(
                  'Buku Paling Sering Dipinjam',
                  style: AppTypography.sectionTitle(),
                ),
                const SizedBox(height: 10),
                if (summary.topBooks.isEmpty)
                  const EmptyStateView(
                    title: 'Belum ada transaksi di periode ini',
                    message:
                        'Pilih rentang periode lain untuk melihat ringkasan.',
                  )
                else
                  ...summary.topBooks.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.$1,
                                style: AppTypography.cardTitle(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${entry.$2}x dipinjam',
                              style: AppTypography.monoData(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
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

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.caption()),
          Text(
            value,
            style: AppTypography.monoData(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FineRow extends StatelessWidget {
  final String label;
  final int amount;
  final Color color;

  const _FineRow({
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(label, style: AppTypography.body())),
        Text(
          ReminderFormatter.formatRupiah(amount),
          style: AppTypography.monoData(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
