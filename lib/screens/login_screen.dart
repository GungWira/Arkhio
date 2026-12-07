import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/arkhio_patterns.dart';
import '../widgets/glass_card.dart';
import '../widgets/mesh_background.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _authError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _authError = null;
    });

    final auth = ref.read(authNotifierProvider);
    final error = _isRegisterMode
        ? await auth.register(
            email: _emailController.text,
            password: _passwordController.text,
          )
        : await auth.login(
            email: _emailController.text,
            password: _passwordController.text,
          );

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _authError = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MeshBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header brand lockup
                    Row(
                      children: [
                        const ArkhioBrandMark(size: 46),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Arkhio', style: AppTypography.pageTitle()),
                              Text(
                                'Manajemen Perpustakaan',
                                style: AppTypography.caption(),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    GlassCard(
                      frosted: true,
                      borderRadius: 24,
                      padding: EdgeInsets.zero,
                      child: Stack(
                        children: [
                          const Positioned(
                            top: 0,
                            right: 0,
                            child: HeroCornerAccent(size: 72),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(22),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    _isRegisterMode
                                        ? 'Buat akun pengurus baru'
                                        : 'Masuk ke Arkhio',
                                    style: AppTypography.pageTitle().copyWith(
                                      fontSize: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _isRegisterMode
                                        ? 'Daftarkan email dan password pengurus untuk mengelola perpustakaan.'
                                        : 'Masuk dengan email dan password pengurus Anda.',
                                    style: AppTypography.caption(),
                                  ),
                                  const SizedBox(height: 20),

                                  Text(
                                    'Email',
                                    style: AppTypography.caption(
                                      color: AppColors.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      hintText: 'admin@arkhio.id',
                                      prefixIcon: Icon(
                                        LucideIcons.mail,
                                        size: 18,
                                      ),
                                    ),
                                    validator: (val) {
                                      final text = (val ?? '').trim();
                                      if (text.isEmpty) {
                                        return 'Email wajib diisi.';
                                      }
                                      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                                          .hasMatch(text)) {
                                        return 'Format email tidak valid.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),

                                  Text(
                                    'Password',
                                    style: AppTypography.caption(
                                      color: AppColors.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _submit(),
                                    decoration: InputDecoration(
                                      hintText: 'Minimal 6 karakter',
                                      prefixIcon: const Icon(
                                        LucideIcons.lock,
                                        size: 18,
                                      ),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? LucideIcons.eye
                                              : LucideIcons.eyeOff,
                                          size: 18,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                      ),
                                    ),
                                    validator: (val) {
                                      if (val == null || val.length < 6) {
                                        return 'Password minimal 6 karakter.';
                                      }
                                      return null;
                                    },
                                  ),

                                  if (_authError != null) ...[
                                    const SizedBox(height: 14),
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.dangerBg,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        _authError!,
                                        style: AppTypography.caption(
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ),
                                  ],

                                  const SizedBox(height: 20),
                                  FilledButton(
                                    onPressed: _isSubmitting ? null : _submit,
                                    child: _isSubmitting
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Text(
                                            _isRegisterMode
                                                ? 'Daftar & Masuk'
                                                : 'Masuk',
                                          ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextButton(
                                    onPressed: () => setState(() {
                                      _isRegisterMode = !_isRegisterMode;
                                      _authError = null;
                                    }),
                                    child: Text(
                                      _isRegisterMode
                                          ? 'Sudah punya akun? Masuk'
                                          : 'Belum punya akun? Daftar',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: () => ref
                            .read(authNotifierProvider)
                            .logout(showOnboardingAgain: true),
                        child: const Text('Lihat pengenalan aplikasi'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
