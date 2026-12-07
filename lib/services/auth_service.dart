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

  static const defaultEmail = 'admin@arkhio.id';
  static const defaultPassword = 'arkhio123';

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
    final savedEmail = prefs.getString(_keyRegisteredEmail);
    final savedPassword = prefs.getString(_keyRegisteredPassword);

    final matchesDefault =
        normalizedEmail == defaultEmail && password == defaultPassword;
    final matchesSaved = savedEmail != null &&
        normalizedEmail == savedEmail &&
        password == savedPassword;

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
    final prefs = await SharedPreferences.getInstance();
    final normalizedEmail = email.trim().toLowerCase();
    await prefs.setString(_keyRegisteredEmail, normalizedEmail);
    await prefs.setString(_keyRegisteredPassword, password);
    await prefs.setString(_keyLoggedInEmail, normalizedEmail);
    await prefs.setBool(_keyOnboardingDone, true);
    return null;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyLoggedInEmail);
  }
}
