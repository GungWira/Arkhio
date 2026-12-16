import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../logic/reminder_formatter.dart';
import '../logic/text_case_formatter.dart';
import '../models/member.dart';
import '../providers/auth_provider.dart';
import '../providers/library_providers.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/glass_card.dart';
import '../widgets/mesh_background.dart';
import '../widgets/ocr_picker_sheet.dart';

class MemberFormScreen extends ConsumerStatefulWidget {
  final int? memberId;

  const MemberFormScreen({super.key, this.memberId});

  @override
  ConsumerState<MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends ConsumerState<MemberFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nimController = TextEditingController();
  final _waController = TextEditingController();
  final _adminEmailController = TextEditingController();
  final _adminPasswordController = TextEditingController();

  bool _isSaving = false;
  bool _isLoadingInitial = false;
  bool _isScanning = false;
  bool _obscurePassword = true;
  MemberRole _role = MemberRole.borrower;
  Member? _existingMember;
  String? _ktmPhotoPath;
  String? _lastScannedKtmPath;
  List<String> _scannedLines = [];

  bool get _isEdit => widget.memberId != null;
  bool get _wasExistingManager =>
      _existingMember != null &&
      _existingMember!.isManager &&
      (_existingMember!.adminEmail?.isNotEmpty ?? false);

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _loadExistingMember();
    }
  }

  Future<void> _loadExistingMember() async {
    setState(() => _isLoadingInitial = true);
    final summary = await ref
        .read(memberServiceProvider)
        .getMemberSummary(widget.memberId!);
    if (!mounted) return;
    if (summary != null) {
      _existingMember = summary.member;
      _nameController.text = summary.member.name;
      _nimController.text = summary.member.memberNumber;
      _waController.text = summary.member.whatsapp ?? '';
      _ktmPhotoPath = summary.member.ktmPhotoPath;
      _role = summary.member.role;
      _adminEmailController.text = summary.member.adminEmail ?? '';
    }
    setState(() => _isLoadingInitial = false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nimController.dispose();
    _waController.dispose();
    _adminEmailController.dispose();
    _adminPasswordController.dispose();
    super.dispose();
  }

  Future<void> _useScannedKtmAsPhoto() async {
    if (_lastScannedKtmPath == null) return;
    try {
      final saved = await ref
          .read(coverStorageServiceProvider)
          .saveFromExistingFile(_lastScannedKtmPath!);
      if (!mounted) return;
      setState(() => _ktmPhotoPath = saved);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto hasil scan KTM dipasang.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan foto KTM: $e')),
      );
    }
  }

  Future<void> _uploadKtmPhoto() async {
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
              Text('Unggah Foto KTM', style: AppTypography.sectionTitle()),
              const SizedBox(height: 6),
              Text(
                _lastScannedKtmPath != null
                    ? 'Gunakan langsung foto hasil scan KTM, atau ambil foto baru.'
                    : 'Pilih foto KTM dari kamera atau galeri perangkat.',
                style: AppTypography.caption(),
              ),
              const SizedBox(height: 16),
              if (_lastScannedKtmPath != null) ...[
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
      await _useScannedKtmAsPhoto();
      return;
    }

    final source =
        choice == 'camera' ? ImageSource.camera : ImageSource.gallery;
    try {
      final saved = await ref
          .read(coverStorageServiceProvider)
          .pickAndSaveCover(source: source);
      if (saved != null && mounted) {
        setState(() => _ktmPhotoPath = saved);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto KTM berhasil diunggah.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengunggah foto KTM: $e')),
      );
    }
  }

  Future<void> _scanKtmOnce() async {
    final source = await showModalBottomSheet<ImageSource>(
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
              Text('Scan KTM', style: AppTypography.sectionTitle()),
              const SizedBox(height: 6),
              Text(
                'Foto KTM sekali untuk membaca Nama, NIM, dan sekaligus bisa dijadikan lampiran foto KTM.',
                style: AppTypography.caption(),
              ),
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

    if (source == null || !mounted) return;

    setState(() => _isScanning = true);
    try {
      final result = await ref.read(ocrServiceProvider).scanText(source: source);
      if (!mounted || result == null) return;

      if (result.lines.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Teks KTM tidak terbaca. Coba foto lebih jelas.'),
          ),
        );
        return;
      }

      setState(() {
        _scannedLines = result.lines;
        _lastScannedKtmPath = result.imagePath;
      });
      if (result.detectedNim != null) {
        _nimController.text = result.detectedNim!;
      }
      if (result.suggestedName != null) {
        _nameController.text = TextCaseFormatter.applyCase(
          result.suggestedName!,
          TextCaseMode.titleCase,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${result.lines.length} teks KTM terbaca. Foto juga siap dipasang sebagai lampiran KTM.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memindai KTM: $e')),
      );
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _pickFromScan({
    required TextEditingController controller,
    required String fieldName,
    required TextCaseMode defaultMode,
  }) async {
    if (_scannedLines.isEmpty) {
      await _scanKtmOnce();
      if (_scannedLines.isEmpty || !mounted) return;
    }

    final combined = await showOcrCombinerSheet(
      context: context,
      title: 'Pilih $fieldName dari Hasil Scan',
      lines: _scannedLines,
      initialCaseMode: defaultMode,
    );
    if (combined != null && mounted) {
      controller.text = combined;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final authService = ref.read(authServiceProvider);
    final normalizedAdminEmail = _role == MemberRole.manager
        ? _adminEmailController.text.trim().toLowerCase()
        : null;
    final previousAdminEmail = _existingMember?.adminEmail;
    var createdNewAdminAccount = false;

    try {
      if (_role == MemberRole.manager && normalizedAdminEmail != null) {
        final authError = await authService.upsertAdminAccount(
          email: normalizedAdminEmail,
          password: _adminPasswordController.text,
          previousEmail: previousAdminEmail,
        );
        if (authError != null) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(authError)),
          );
          return;
        }
        createdNewAdminAccount = previousAdminEmail == null;
      }

      final normalizedWa =
          ReminderFormatter.normalizeWhatsappNumber(_waController.text);
      final member = Member(
        id: _existingMember?.id,
        name: _nameController.text.trim(),
        memberNumber: _nimController.text.trim(),
        whatsapp: normalizedWa.isEmpty ? null : normalizedWa,
        ktmPhotoPath: _ktmPhotoPath,
        role: _role,
        adminEmail: normalizedAdminEmail,
        createdAt: _existingMember?.createdAt ?? DateTime.now(),
      );

      if (_isEdit) {
        await ref.read(libraryActionsProvider).updateMember(member);
        if (_role == MemberRole.borrower &&
            previousAdminEmail != null &&
            previousAdminEmail.isNotEmpty) {
          await authService.removeAdminAccount(previousAdminEmail);
        }
      } else {
        await ref.read(libraryActionsProvider).addMember(member);
      }

      if (!mounted) return;
      final successMsg = _isEdit
          ? 'Data ${_role == MemberRole.manager ? 'pengelola' : 'anggota'} diperbarui.'
          : _role == MemberRole.manager
              ? 'Pengelola baru ditambahkan dan sudah dapat login.'
              : 'Anggota baru berhasil ditambahkan.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMsg)),
      );
      context.pop();
    } catch (e) {
      if (createdNewAdminAccount && normalizedAdminEmail != null) {
        await authService.removeAdminAccount(normalizedAdminEmail);
      }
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
    final hasKtmPhoto = _ktmPhotoPath != null &&
        _ktmPhotoPath!.isNotEmpty &&
        File(_ktmPhotoPath!).existsSync();

    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(_isEdit ? 'Edit Anggota' : 'Tambah Anggota'),
        ),
        body: _isLoadingInitial
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                  children: [
                    // Role Toggle: Anggota Peminjam (default) vs Pengelola
                    GlassCard(
                      frosted: true,
                      borderRadius: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Peran Anggota',
                            style: AppTypography.sectionTitle(),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft.withValues(
                                alpha: 0.65,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                _RoleToggleButton(
                                  label: MemberRole.borrower.label,
                                  icon: LucideIcons.user,
                                  selected: _role == MemberRole.borrower,
                                  onTap: () => setState(
                                    () => _role = MemberRole.borrower,
                                  ),
                                ),
                                _RoleToggleButton(
                                  label: MemberRole.manager.label,
                                  icon: LucideIcons.shieldCheck,
                                  selected: _role == MemberRole.manager,
                                  onTap: () => setState(
                                    () => _role = MemberRole.manager,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _role == MemberRole.manager
                                ? 'Pengelola mendapat akun login untuk mengelola perpustakaan dan tetap dapat meminjam buku.'
                                : 'Anggota peminjam terdaftar untuk meminjam buku (maks. 3 buku aktif).',
                            style: AppTypography.caption(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Upload Foto KTM Card
                    GlassCard(
                      frosted: true,
                      borderRadius: 20,
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: hasKtmPhoto
                                ? Image.file(
                                    File(_ktmPhotoPath!),
                                    width: 84,
                                    height: 58,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    width: 84,
                                    height: 58,
                                    color: AppColors.primarySoft,
                                    child: const Icon(
                                      LucideIcons.idCard,
                                      size: 26,
                                      color: AppColors.primary,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Foto KTM',
                                  style: AppTypography.sectionTitle(),
                                ),
                                Text(
                                  hasKtmPhoto
                                      ? 'Foto KTM terpasang.'
                                      : 'Opsional sebagai identitas anggota.',
                                  style: AppTypography.caption(),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.tonalIcon(
                                      onPressed: _uploadKtmPhoto,
                                      icon: const Icon(
                                        LucideIcons.upload,
                                        size: 14,
                                      ),
                                      label: Text(
                                        hasKtmPhoto
                                            ? 'Ganti Foto'
                                            : 'Unggah KTM',
                                      ),
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 34),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                      ),
                                    ),
                                    if (_lastScannedKtmPath != null)
                                      OutlinedButton.icon(
                                        onPressed: _useScannedKtmAsPhoto,
                                        icon: const Icon(
                                          LucideIcons.scanText,
                                          size: 14,
                                        ),
                                        label: const Text('Pakai Foto Scan'),
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 34),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                          ),
                                        ),
                                      ),
                                    if (hasKtmPhoto)
                                      TextButton(
                                        onPressed: () => setState(
                                          () => _ktmPhotoPath = null,
                                        ),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.danger,
                                          minimumSize: const Size(0, 34),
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

                    GlassCard(
                      frosted: true,
                      borderRadius: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Data Mahasiswa',
                                style: AppTypography.sectionTitle(),
                              ),
                              FilledButton.icon(
                                onPressed: _isScanning ? null : _scanKtmOnce,
                                icon: _isScanning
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
                                        size: 15,
                                      ),
                                label: Text(
                                  _scannedLines.isEmpty
                                      ? 'Scan KTM'
                                      : 'Scan Ulang',
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.deepNavy,
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Nama lengkap',
                                style: AppTypography.caption(
                                  color: AppColors.inkPrimary,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _pickFromScan(
                                  controller: _nameController,
                                  fieldName: 'Nama',
                                  defaultMode: TextCaseMode.titleCase,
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
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: Budi Santoso',
                            ),
                            validator: (val) {
                              if (val == null || val.trim().length < 2) {
                                return 'Nama anggota wajib diisi minimal 2 karakter.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'NIM / Nomor Anggota',
                                style: AppTypography.caption(
                                  color: AppColors.inkPrimary,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _pickFromScan(
                                  controller: _nimController,
                                  fieldName: 'NIM',
                                  defaultMode: TextCaseMode.original,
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
                            controller: _nimController,
                            textInputAction: TextInputAction.next,
                            style: AppTypography.monoData(
                              color: AppColors.inkPrimary,
                              fontSize: 14,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Contoh: 230101045',
                            ),
                            validator: (val) {
                              if (val == null || val.trim().length < 4) {
                                return 'NIM atau nomor anggota minimal 4 karakter.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          Text(
                            'No. WhatsApp',
                            style: AppTypography.caption(
                              color: AppColors.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _waController,
                            keyboardType: TextInputType.phone,
                            style: AppTypography.monoData(
                              color: AppColors.inkPrimary,
                              fontSize: 14,
                            ),
                            decoration: const InputDecoration(
                              hintText: '081234567890',
                              prefixIcon: Icon(LucideIcons.phone, size: 17),
                            ),
                            validator: (val) {
                              final raw = (val ?? '').trim();
                              if (raw.isEmpty) return null;
                              final normalized =
                                  ReminderFormatter.normalizeWhatsappNumber(
                                raw,
                              );
                              if (normalized.length < 10) {
                                return 'Nomor WhatsApp minimal 10 digit.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    if (_role == MemberRole.manager) ...[
                      const SizedBox(height: 14),
                      GlassCard(
                        frosted: true,
                        borderRadius: 20,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  LucideIcons.shieldCheck,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Akun Login Pengelola',
                                  style: AppTypography.sectionTitle(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Digunakan untuk masuk ke Arkhio sebagai pengurus tambahan.',
                              style: AppTypography.caption(),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Email Pengelola',
                              style: AppTypography.caption(
                                color: AppColors.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _adminEmailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                hintText: 'Contoh: pengelola@arkhio.id',
                                prefixIcon: Icon(LucideIcons.mail, size: 17),
                              ),
                              validator: (val) {
                                if (_role != MemberRole.manager) return null;
                                final text = (val ?? '').trim().toLowerCase();
                                if (text.isEmpty) {
                                  return 'Email pengelola wajib diisi.';
                                }
                                if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                                    .hasMatch(text)) {
                                  return 'Format email tidak valid.';
                                }
                                if (text == AuthService.defaultEmail) {
                                  return 'Gunakan email selain akun bawaan ${AuthService.defaultEmail}.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Password Pengelola',
                              style: AppTypography.caption(
                                color: AppColors.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _adminPasswordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                hintText: _wasExistingManager
                                    ? 'Kosongkan jika tidak diganti'
                                    : 'Minimal 6 karakter',
                                prefixIcon: const Icon(
                                  LucideIcons.lock,
                                  size: 17,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? LucideIcons.eye
                                        : LucideIcons.eyeOff,
                                    size: 18,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                ),
                              ),
                              validator: (val) {
                                if (_role != MemberRole.manager) return null;
                                final text = val ?? '';
                                if (_wasExistingManager && text.isEmpty) {
                                  return null;
                                }
                                if (text.length < 6) {
                                  return 'Password pengelola minimal 6 karakter.';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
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
                          : Text(
                              _isEdit
                                  ? 'Simpan Perubahan'
                                  : _role == MemberRole.manager
                                      ? 'Simpan Pengelola'
                                      : 'Simpan Anggota',
                            ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _RoleToggleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleToggleButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.deepNavy : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? Colors.white : AppColors.inkSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(
                    color: selected ? Colors.white : AppColors.inkSecondary,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
