import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../logic/text_case_formatter.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Multi-select OCR combiner sheet:
/// Users can tap multiple scanned lines or words in order (joined with spaces)
/// and choose between Original, lowercase, UPPERCASE, or Title Case.
Future<String?> showOcrCombinerSheet({
  required BuildContext context,
  required String title,
  required List<String> lines,
  TextCaseMode initialCaseMode = TextCaseMode.titleCase,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _OcrCombinerContent(
      title: title,
      lines: lines,
      initialCaseMode: initialCaseMode,
    ),
  );
}

class _OcrCombinerContent extends StatefulWidget {
  final String title;
  final List<String> lines;
  final TextCaseMode initialCaseMode;

  const _OcrCombinerContent({
    required this.title,
    required this.lines,
    required this.initialCaseMode,
  });

  @override
  State<_OcrCombinerContent> createState() => _OcrCombinerContentState();
}

class _OcrCombinerContentState extends State<_OcrCombinerContent> {
  final List<String> _selectedSegments = [];
  late TextCaseMode _caseMode;
  bool _splitByWord = false;

  @override
  void initState() {
    super.initState();
    _caseMode = widget.initialCaseMode;
  }

  List<String> get _availableTokens {
    if (!_splitByWord) return widget.lines;
    final words = <String>[];
    for (final line in widget.lines) {
      for (final word in line.split(RegExp(r'\s+'))) {
        final cleaned = word.trim();
        if (cleaned.isNotEmpty) words.add(cleaned);
      }
    }
    return words;
  }

  String get _previewText => TextCaseFormatter.combineAndFormat(
        _selectedSegments,
        mode: _caseMode,
      );

  void _toggleSegment(String segment) {
    setState(() {
      if (_selectedSegments.contains(segment)) {
        _selectedSegments.remove(segment);
      } else {
        _selectedSegments.add(segment);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _availableTokens;
    final preview = _previewText;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.78,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.glassLine,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Header + mode toggle (Per Baris / Per Kata)
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title, style: AppTypography.sectionTitle()),
                        Text(
                          'Ketuk 1 atau beberapa teks berurutan untuk digabung.',
                          style: AppTypography.caption(),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _splitByWord = !_splitByWord;
                      _selectedSegments.clear();
                    }),
                    child: Text(_splitByWord ? 'Mode Baris' : 'Mode Kata'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Live Combined Preview Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.canvasBase,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: preview.isEmpty
                        ? AppColors.glassLine
                        : AppColors.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pratinjau gabungan',
                            style: AppTypography.caption(
                              color: AppColors.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            preview.isEmpty
                                ? 'Belum ada teks dipilih...'
                                : preview,
                            style: preview.isEmpty
                                ? AppTypography.body(color: AppColors.inkMuted)
                                : AppTypography.cardTitle(
                                    color: AppColors.deepNavy,
                                  ),
                          ),
                        ],
                      ),
                    ),
                    if (_selectedSegments.isNotEmpty)
                      IconButton(
                        tooltip: 'Bersihkan pilihan',
                        icon: const Icon(LucideIcons.rotateCcw, size: 18),
                        onPressed: () =>
                            setState(() => _selectedSegments.clear()),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Case Format Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _CaseChip(
                      label: 'Kapital Awal',
                      selected: _caseMode == TextCaseMode.titleCase,
                      onTap: () =>
                          setState(() => _caseMode = TextCaseMode.titleCase),
                    ),
                    const SizedBox(width: 6),
                    _CaseChip(
                      label: 'KAPITAL SEMUA',
                      selected: _caseMode == TextCaseMode.uppercase,
                      onTap: () =>
                          setState(() => _caseMode = TextCaseMode.uppercase),
                    ),
                    const SizedBox(width: 6),
                    _CaseChip(
                      label: 'lowercase',
                      selected: _caseMode == TextCaseMode.lowercase,
                      onTap: () =>
                          setState(() => _caseMode = TextCaseMode.lowercase),
                    ),
                    const SizedBox(width: 6),
                    _CaseChip(
                      label: 'Asli',
                      selected: _caseMode == TextCaseMode.original,
                      onTap: () =>
                          setState(() => _caseMode = TextCaseMode.original),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Selectable OCR chips
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: tokens.map((token) {
                      final orderIndex = _selectedSegments.indexOf(token);
                      final isSelected = orderIndex >= 0;

                      return GestureDetector(
                        onTap: () => _toggleSegment(token),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.deepNavy
                                : AppColors.canvasBase,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.deepNavy
                                  : AppColors.glassLine,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isSelected) ...[
                                Container(
                                  width: 20,
                                  height: 20,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: AppColors.cyanBright,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${orderIndex + 1}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.deepNavy,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Flexible(
                                child: Text(
                                  token,
                                  style: AppTypography.body(
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.inkPrimary,
                                  ).copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Apply CTA
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: preview.isEmpty
                      ? null
                      : () => Navigator.of(context).pop(preview),
                  icon: const Icon(LucideIcons.check, size: 16),
                  label: const Text('Gunakan Teks Ini'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CaseChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CaseChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.primarySoft,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: AppTypography.caption(
            color: selected ? Colors.white : AppColors.primary,
          ).copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
