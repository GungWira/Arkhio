import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AuthSession {
  final bool onboardingDone;
  final String? loggedInEmail;

  const AuthSession({
    required this.onboardingDone,
    this.loggedInEmail,
  });

  bool get isLoggedIn => loggedInEmail != null && loggedInEmail!.isNotEmpty;
}

class AuthService {
  static const _keyOnboardingDone = 'arkhio_onboarding_done';
  static const _keyLoggedInEmail = 'arkhio_logged_in_email';
  static const _keyRegisteredEmail = 'arkhio_registered_email';
  static const _keyRegisteredPassword = 'arkhio_registered_password';
  static const _keyAdminAccounts = 'arkhio_admin_accounts';

  static const defaultEmail = 'admin@arkhio.id';
  static const defaultPassword = 'arkhio123';

  Future<Map<String, String>> _loadAdminAccounts(
    SharedPreferences prefs,
  ) async {
    final accounts = <String, String>{};
    final legacyEmail = prefs.getString(_keyRegisteredEmail);
    final legacyPassword = prefs.getString(_keyRegisteredPassword);
    if (legacyEmail != null &&
        legacyEmail.isNotEmpty &&
        legacyPassword != null &&
        legacyPassword.isNotEmpty) {
      accounts[legacyEmail.trim().toLowerCase()] = legacyPassword;
    }

    final rawJson = prefs.getString(_keyAdminAccounts);
    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final key = entry.key.toString().trim().toLowerCase();
            final val = entry.value.toString();
            if (key.isNotEmpty && val.isNotEmpty) {
              accounts[key] = val;
            }
          }
        }
      } catch (_) {
        // Ignore malformed local cache and keep valid accounts.
      }
    }
    return accounts;
  }

  Future<void> _saveAdminAccounts(
    SharedPreferences prefs,
    Map<String, String> accounts,
  ) async {
    await prefs.setString(_keyAdminAccounts, jsonEncode(accounts));
  }

  Future<AuthSession> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    return AuthSession(
      onboardingDone: prefs.getBool(_keyOnboardingDone) ?? false,
      loggedInEmail: prefs.getString(_keyLoggedInEmail),
    );
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingDone, true);
  }

  Future<void> resetOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingDone, false);
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizedEmail = email.trim().toLowerCase();
    final accounts = await _loadAdminAccounts(prefs);

    final matchesDefault =
        normalizedEmail == defaultEmail && password == defaultPassword;
    final matchesSaved = accounts[normalizedEmail] == password;

    if (!matchesDefault && !matchesSaved) {
      return 'Email atau password tidak sesuai. Periksa kembali atau daftar akun baru.';
    }

    await prefs.setString(_keyLoggedInEmail, normalizedEmail);
    await prefs.setBool(_keyOnboardingDone, true);
    return null;
  }

  Future<String?> register({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail == defaultEmail) {
      return 'Email admin bawaan tidak dapat didaftarkan ulang.';
    }

    final prefs = await SharedPreferences.getInstance();
    final accounts = await _loadAdminAccounts(prefs);
    if (accounts.containsKey(normalizedEmail)) {
      return 'Email ini sudah terdaftar. Silakan masuk dengan akun tersebut.';
    }

    accounts[normalizedEmail] = password;
    await _saveAdminAccounts(prefs, accounts);
    await prefs.setString(_keyRegisteredEmail, normalizedEmail);
    await prefs.setString(_keyRegisteredPassword, password);
    await prefs.setString(_keyLoggedInEmail, normalizedEmail);
    await prefs.setBool(_keyOnboardingDone, true);
    return null;
  }

  /// Adds or updates a manager (pengelola) login account without changing
  /// the currently logged-in session.
  Future<String?> upsertAdminAccount({
    required String email,
    String? password,
    String? previousEmail,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPrev = previousEmail?.trim().toLowerCase();

    if (normalizedEmail == defaultEmail) {
      return 'Email $defaultEmail dipakai oleh akun pengurus bawaan. Gunakan email lain.';
    }

    final prefs = await SharedPreferences.getInstance();
    final accounts = await _loadAdminAccounts(prefs);

    final isSameAccount =
        normalizedPrev != null && normalizedPrev == normalizedEmail;
    if (!isSameAccount && accounts.containsKey(normalizedEmail)) {
      return 'Email pengelola ini sudah terdaftar. Gunakan email lain.';
    }

    String? resolvedPassword =
        (password != null && password.isNotEmpty) ? password : null;
    if (resolvedPassword == null && normalizedPrev != null) {
      resolvedPassword = accounts[normalizedPrev];
    }

    if (resolvedPassword == null || resolvedPassword.length < 6) {
      return 'Password pengelola wajib diisi minimal 6 karakter.';
    }

    if (normalizedPrev != null && normalizedPrev != normalizedEmail) {
      accounts.remove(normalizedPrev);
    }
    accounts[normalizedEmail] = resolvedPassword;
    await _saveAdminAccounts(prefs, accounts);

    if (prefs.getString(_keyLoggedInEmail) == normalizedPrev &&
        normalizedPrev != null &&
        normalizedPrev != normalizedEmail) {
      await prefs.setString(_keyLoggedInEmail, normalizedEmail);
    }
    return null;
  }

  Future<void> removeAdminAccount(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || normalizedEmail == defaultEmail) return;

    final prefs = await SharedPreferences.getInstance();
    final accounts = await _loadAdminAccounts(prefs);
    accounts.remove(normalizedEmail);
    await _saveAdminAccounts(prefs, accounts);

    if (prefs.getString(_keyRegisteredEmail)?.trim().toLowerCase() ==
        normalizedEmail) {
      await prefs.remove(_keyRegisteredEmail);
      await prefs.remove(_keyRegisteredPassword);
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyLoggedInEmail);
  }
}
