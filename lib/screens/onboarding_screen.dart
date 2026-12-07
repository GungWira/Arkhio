import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/arkhio_patterns.dart';
import '../widgets/glass_card.dart';
import '../widgets/mesh_background.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(authNotifierProvider).completeOnboarding();
  }

  void _next() {
    if (_pageIndex < 2) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final slides = [
      (
        tag: '01 · Katalog & Sampul',
        title: 'Kelola rak buku kelas tanpa ribet',
        desc:
            'Catat judul, penulis, ISBN, jumlah eksemplar, dan foto sampul buku. Status ketersediaan dihitung otomatis setiap ada peminjaman.',
        visual: const _SlideVisualBooks(),
      ),
      (
        tag: '02 · Aturan & Denda',
        title: 'Pinjam, kembali, dan hitung denda otomatis',
        desc:
            'Maksimal 3 buku aktif per anggota selama 7 hari. Keterlambatan langsung dihitung Rp1.000/hari (maks Rp20.000) lengkap dengan tombol Ingatkan.',
        visual: const _SlideVisualRules(),
      ),
      (
        tag: '03 · Scan & Fuzzy Search',
        title: 'Scan sekali, gabung kata cepat',
        desc:
            'Pindai barcode ISBN atau teks cover buku dan KTM secara offline. Pilih beberapa kata berurutan dan atur format huruf dalam satu ketukan.',
        visual: const _SlideVisualScan(),
      ),
    ];

    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const ArkhioBrandMark(size: 32),
                        const SizedBox(width: 10),
                        Text('Arkhio', style: AppTypography.sectionTitle()),
                      ],
                    ),
                    TextButton(
                      onPressed: _finish,
                      child: const Text('Lewati'),
                    ),
                  ],
                ),
              ),

              // Slides
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: slides.length,
                  onPageChanged: (index) => setState(() => _pageIndex = index),
                  itemBuilder: (context, index) {
                    final slide = slides[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GlassCard(
                            frosted: true,
                            borderRadius: 28,
                            padding: const EdgeInsets.all(24),
                            child: SizedBox(
                              height: 210,
                              width: double.infinity,
                              child: slide.visual,
                            ),
                          ),
                          const SizedBox(height: 28),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                slide.tag,
                                style: AppTypography.monoData(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              slide.title,
                              style: AppTypography.pageTitle().copyWith(
                                fontSize: 25,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              slide.desc,
                              style: AppTypography.body(),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Indicator + CTA
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Row(
                  children: [
                    Row(
                      children: List.generate(slides.length, (i) {
                        final active = i == _pageIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 6),
                          width: active ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primary
                                : AppColors.primary.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        );
                      }),
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: _next,
                      icon: Icon(
                        _pageIndex == 2
                            ? LucideIcons.logIn
                            : LucideIcons.arrowRight,
                        size: 16,
                      ),
                      label: Text(_pageIndex == 2 ? 'Mulai Masuk' : 'Lanjut'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideVisualBooks extends StatelessWidget {
  const _SlideVisualBooks();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        const Positioned(top: 0, right: 0, child: HeroCornerAccent(size: 72)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            BookCoverTile(seed: '9786021514912', width: 64, height: 84),
            SizedBox(width: 14),
            BookCoverTile(seed: '9780132350884', width: 76, height: 100),
            SizedBox(width: 14),
            BookCoverTile(seed: '9781950325719', width: 64, height: 84),
          ],
        ),
      ],
    );
  }
}

class _SlideVisualRules extends StatelessWidget {
  const _SlideVisualRules();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _RulePill(label: 'Maks', value: '3 Buku', color: AppColors.primary),
            const SizedBox(width: 10),
            _RulePill(label: 'Tempo', value: '7 Hari', color: AppColors.deepNavy),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.dangerBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.clockAlert, size: 18, color: AppColors.danger),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Denda Rp1.000/hari · Maks Rp20.000',
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.monoData(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RulePill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _RulePill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        children: [
          Text(label, style: AppTypography.caption()),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTypography.monoData(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideVisualScan extends StatelessWidget {
  const _SlideVisualScan();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const ArkhioBrandMark(size: 64),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: const [
            _MiniChip(number: '1', text: 'Atomic'),
            _MiniChip(number: '2', text: 'Habits'),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Hasil: Atomic Habits',
          style: AppTypography.monoData(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String number;
  final String text;

  const _MiniChip({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.deepNavy,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 9,
            backgroundColor: AppColors.cyanBright,
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.deepNavy,
              ),
            ),
          ),
          const SizedBox(width: 7),
          Text(
            text,
            style: AppTypography.caption(color: Colors.white)
                .copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
