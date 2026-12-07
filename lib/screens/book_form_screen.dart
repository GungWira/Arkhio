import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../logic/loan_rules.dart';
import '../logic/text_case_formatter.dart';
import '../models/book.dart';
import '../providers/library_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/arkhio_patterns.dart';
import '../widgets/glass_card.dart';
import '../widgets/mesh_background.dart';
import '../widgets/ocr_picker_sheet.dart';

class BookFormScreen extends ConsumerStatefulWidget {
  final int? bookId;

  const BookFormScreen({super.key, this.bookId});

  @override
  ConsumerState<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends ConsumerState<BookFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _isbnController = TextEditingController();
  final _copiesController = TextEditingController(text: '1');

  bool _isSaving = false;
  bool _isLoadingInitial = false;
  bool _isScanningOcr = false;
  Book? _existingBook;
  String? _coverPath;

  /// Cached lines and image path from a single OCR scan so user can pick
  /// for Judul, Penulis, or directly reuse the photo as book cover.
  List<String> _scannedLines = [];
  String? _lastScannedImagePath;

  bool get _isEdit => widget.bookId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _loadExistingBook();
    }
  }

  Future<void> _loadExistingBook() async {
    setState(() => _isLoadingInitial = true);
    final data = await ref
        .read(bookServiceProvider)
        .getBookWithAvailability(widget.bookId!);
    if (!mounted) return;
    if (data != null) {
      _existingBook = data.book;
      _titleController.text = data.book.title;
      _authorController.text = data.book.author;
      _isbnController.text = data.book.isbn;
      _copiesController.text = data.book.totalCopies.toString();
      _coverPath = data.book.coverPath;
    }
    setState(() => _isLoadingInitial = false);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _isbnController.dispose();
    _copiesController.dispose();
    super.dispose();
  }

  Future<ImageSource?> _pickImageSource(String title, String subtitle) {
    return showModalBottomSheet<ImageSource>(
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
              Text(title, style: AppTypography.sectionTitle()),
              const SizedBox(height: 6),
              Text(subtitle, style: AppTypography.caption()),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(ctx).pop(ImageSource.camera),
                      icon: const Icon(LucideIcons.camera, size: 18),
                      label: const Text('Kamera'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          Navigator.of(ctx).pop(ImageSource.gallery),
                      icon: const Icon(LucideIcons.image, size: 18),
                      label: const Text('Galeri'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _useScannedPhotoAsCover() async {
    if (_lastScannedImagePath == null) return;
    try {
      final savedPath = await ref
          .read(coverStorageServiceProvider)
          .saveFromExistingFile(_lastScannedImagePath!);
      if (!mounted) return;
      setState(() => _coverPath = savedPath);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto hasil scan dipasang sebagai sampul buku.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memakai foto hasil scan: $e')),
      );
    }
  }

  Future<void> _uploadCoverPhoto() async {
    final choice = await showModalBottomSheet<String>(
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
              Text('Unggah Foto Sampul Buku', style: AppTypography.sectionTitle()),
              const SizedBox(height: 6),
              Text(
                _lastScannedImagePath != null
                    ? 'Gunakan langsung foto hasil scan, atau ambil foto baru.'
                    : 'Pilih foto sampul dari kamera atau galeri perangkat.',
                style: AppTypography.caption(),
              ),
              const SizedBox(height: 16),
              if (_lastScannedImagePath != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(ctx).pop('scanned'),
                    icon: const Icon(LucideIcons.scanText, size: 18),
                    label: const Text('Pakai Foto Hasil Scan'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.deepNavy,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(ctx).pop('camera'),
                      icon: const Icon(LucideIcons.camera, size: 18),
                      label: const Text('Kamera'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(ctx).pop('gallery'),
                      icon: const Icon(LucideIcons.image, size: 18),
                      label: const Text('Galeri'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;

    if (choice == 'scanned') {
      await _useScannedPhotoAsCover();
      return;
    }

    final source =
        choice == 'camera' ? ImageSource.camera : ImageSource.gallery;
    try {
      final savedPath = await ref
          .read(coverStorageServiceProvider)
          .pickAndSaveCover(source: source);
      if (savedPath != null && mounted) {
        setState(() => _coverPath = savedPath);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto sampul buku berhasil diunggah.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengunggah sampul: $e')),
      );
    }
  }

  Future<void> _scanIsbn() async {
    final code = await context.push<String>('/scanner');
    if (code == null || code.trim().isEmpty || !mounted) return;
    _isbnController.text = LoanRules.normalizeIsbn(code);
  }

  /// Scan cover once and cache all detected text lines for reuse across fields.
  Future<void> _scanCoverOnce() async {
    final source = await _pickImageSource(
      'Scan Teks Cover (Sekali Scan)',
      'Foto sampul buku sekali saja. Hasil teksnya bisa langsung dipilih untuk Judul maupun Penulis.',
    );
    if (source == null || !mounted) return;

    setState(() => _isScanningOcr = true);
    try {
      final result = await ref.read(ocrServiceProvider).scanText(source: source);
      if (!mounted) return;
      if (result == null) return;
      if (result.lines.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak ada teks terbaca. Coba foto sampul lebih jelas.'),
          ),
        );
        return;
      }

      setState(() {
        _scannedLines = result.lines;
        _lastScannedImagePath = result.imagePath;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${result.lines.length} teks terbaca. Foto scan juga bisa langsung dipakai sebagai sampul buku.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memindai teks: $e')),
      );
    } finally {
      if (mounted) setState(() => _isScanningOcr = false);
    }
  }

  Future<void> _pickFromScanFor({
    required TextEditingController controller,
    required String fieldName,
  }) async {
    if (_scannedLines.isEmpty) {
      await _scanCoverOnce();
      if (_scannedLines.isEmpty || !mounted) return;
    }

    final combined = await showOcrCombinerSheet(
      context: context,
      title: 'Pilih $fieldName dari Hasil Scan',
      lines: _scannedLines,
      initialCaseMode: TextCaseMode.titleCase,
    );
    if (combined != null && mounted) {
      controller.text = combined;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final book = Book(
        id: _existingBook?.id,
        title: _titleController.text.trim(),
        author: _authorController.text.trim(),
        isbn: LoanRules.normalizeIsbn(_isbnController.text),
        totalCopies: int.parse(_copiesController.text.trim()),
        coverPath: _coverPath,
        createdAt: _existingBook?.createdAt ?? DateTime.now(),
      );

      if (_isEdit) {
        await ref.read(libraryActionsProvider).updateBook(book);
      } else {
        await ref.read(libraryActionsProvider).addBook(book);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Data buku berhasil diperbarui.'
                : 'Buku baru ditambahkan ke rak.',
          ),
        ),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final seedPreview =
        _isbnController.text.isEmpty ? 'arkhio' : _isbnController.text;

    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(_isEdit ? 'Edit Buku' : 'Tambah Buku'),
        ),
        body: _isLoadingInitial
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                  children: [
                    // Section 1: Upload Foto Sampul Buku
                    GlassCard(
                      frosted: true,
                      borderRadius: 20,
                      child: Row(
                        children: [
                          BookCoverTile(
                            seed: seedPreview,
                            coverPath: _coverPath,
                            width: 68,
                            height: 88,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Foto Sampul Buku',
                                  style: AppTypography.sectionTitle(),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _coverPath != null
                                      ? 'Sampul kustom terpasang.'
                                      : 'Opsional. Jika kosong, otomatis memakai motif Quarter-Arc.',
                                  style: AppTypography.caption(),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.tonalIcon(
                                      onPressed: _uploadCoverPhoto,
                                      icon: const Icon(
                                        LucideIcons.upload,
                                        size: 15,
                                      ),
                                      label: Text(
                                        _coverPath != null
                                            ? 'Ganti Foto'
                                            : 'Unggah Sampul',
                                      ),
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 36),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                      ),
                                    ),
                                    if (_lastScannedImagePath != null)
                                      OutlinedButton.icon(
                                        onPressed: _useScannedPhotoAsCover,
                                        icon: const Icon(
                                          LucideIcons.scanText,
                                          size: 15,
                                        ),
                                        label: const Text('Pakai Foto Scan'),
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 36),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                        ),
                                      ),
                                    if (_coverPath != null)
                                      TextButton(
                                        onPressed: () =>
                                            setState(() => _coverPath = null),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.danger,
                                          minimumSize: const Size(0, 36),
                                        ),
                                        child: const Text('Hapus'),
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

                    // Section 2: Quick Scan Once Toolbar (OCR & ISBN)
                    GlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed:
                                      _isScanningOcr ? null : _scanCoverOnce,
                                  icon: _isScanningOcr
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          LucideIcons.scanText,
                                          size: 16,
                                        ),
                                  label: Text(
                                    _scannedLines.isEmpty
                                        ? 'Scan Teks Cover'
                                        : 'Scan Ulang Cover',
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.deepNavy,
                                    minimumSize: const Size(0, 42),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                onPressed: _scanIsbn,
                                icon: const Icon(
                                  LucideIcons.scanBarcode,
                                  size: 16,
                                ),
                                label: const Text('Scan ISBN'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 42),
                                ),
                              ),
                            ],
                          ),
                          if (_scannedLines.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_scannedLines.length} teks siap dipilih. Ketuk "Pilih dari Scan" di kolom Judul atau Penulis untuk gabung kata.',
                                style: AppTypography.caption(
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Section 3: Form Fields
                    GlassCard(
                      frosted: true,
                      borderRadius: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Informasi Buku',
                            style: AppTypography.sectionTitle(),
                          ),
                          const SizedBox(height: 16),

                          // Judul
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Judul buku',
                                style: AppTypography.caption(
                                  color: AppColors.inkPrimary,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _pickFromScanFor(
                                  controller: _titleController,
                                  fieldName: 'Judul',
                                ),
                                icon: const Icon(
                                  LucideIcons.sparkles,
                                  size: 14,
                                ),
                                label: Text(
                                  _scannedLines.isEmpty
                                      ? 'Scan & Pilih'
                                      : 'Pilih dari Scan',
                                ),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                            ],
                          ),
                          TextFormField(
                            controller: _titleController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: Atomic Habits',
                            ),
                            validator: (val) {
                              if (val == null || val.trim().length < 2) {
                                return 'Judul buku wajib diisi minimal 2 karakter.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          // Penulis
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Penulis',
                                style: AppTypography.caption(
                                  color: AppColors.inkPrimary,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _pickFromScanFor(
                                  controller: _authorController,
                                  fieldName: 'Penulis',
                                ),
                                icon: const Icon(
                                  LucideIcons.sparkles,
                                  size: 14,
                                ),
                                label: Text(
                                  _scannedLines.isEmpty
                                      ? 'Scan & Pilih'
                                      : 'Pilih dari Scan',
                                ),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                            ],
                          ),
                          TextFormField(
                            controller: _authorController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: James Clear',
                            ),
                            validator: (val) {
                              if (val == null || val.trim().length < 2) {
                                return 'Nama penulis wajib diisi.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          // ISBN
                          Text(
                            'Nomor ISBN (10 atau 13 digit)',
                            style: AppTypography.caption(
                              color: AppColors.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _isbnController,
                            style: AppTypography.monoData(
                              color: AppColors.inkPrimary,
                              fontSize: 14,
                            ),
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              hintText: '9786021514912',
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'ISBN wajib diisi.';
                              }
                              if (!LoanRules.isValidIsbn(val)) {
                                return 'ISBN harus terdiri dari 10 atau 13 angka.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          Text(
                            'Jumlah eksemplar',
                            style: AppTypography.caption(
                              color: AppColors.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _copiesController,
                            keyboardType: TextInputType.number,
                            style: AppTypography.monoData(
                              color: AppColors.inkPrimary,
                              fontSize: 14,
                            ),
                            decoration: const InputDecoration(hintText: '1'),
                            validator: (val) {
                              final parsed = int.tryParse((val ?? '').trim());
                              if (parsed == null || parsed < 1) {
                                return 'Jumlah eksemplar minimal 1.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _isSaving ? null : _submit,
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Buku'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
