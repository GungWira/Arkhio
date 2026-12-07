import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_service.dart';

class AuthState {
  final bool isInitialized;
  final bool onboardingDone;
  final String? email;

  const AuthState({
    required this.isInitialized,
    required this.onboardingDone,
    this.email,
  });

  bool get isLoggedIn => email != null && email!.isNotEmpty;

  const AuthState.initial()
      : isInitialized = false,
        onboardingDone = false,
        email = null;

  AuthState copyWith({
    bool? isInitialized,
    bool? onboardingDone,
    String? email,
    bool clearEmail = false,
  }) {
    return AuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      email: clearEmail ? null : (email ?? this.email),
    );
  }
}

class AuthNotifier extends ChangeNotifier {
  final AuthService _service;
  AuthState _state;

  AuthNotifier(
    this._service, {
    AuthState? initialState,
  }) : _state = initialState ?? const AuthState.initial() {
    if (!_state.isInitialized) {
      init();
    }
  }

  AuthState get state => _state;

  Future<void> init() async {
    final session = await _service.loadSession();
    _state = AuthState(
      isInitialized: true,
      onboardingDone: session.onboardingDone,
      email: session.loggedInEmail,
    );
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    await _service.completeOnboarding();
    _state = _state.copyWith(isInitialized: true, onboardingDone: true);
    notifyListeners();
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final error = await _service.login(email: email, password: password);
    if (error != null) return error;
    _state = _state.copyWith(
      isInitialized: true,
      onboardingDone: true,
      email: email.trim().toLowerCase(),
    );
    notifyListeners();
    return null;
  }

  Future<String?> register({
    required String email,
    required String password,
  }) async {
    final error = await _service.register(email: email, password: password);
    if (error != null) return error;
    _state = _state.copyWith(
      isInitialized: true,
      onboardingDone: true,
      email: email.trim().toLowerCase(),
    );
    notifyListeners();
    return null;
  }

  Future<void> logout({bool showOnboardingAgain = false}) async {
    await _service.logout();
    if (showOnboardingAgain) {
      await _service.resetOnboarding();
    }
    _state = _state.copyWith(
      isInitialized: true,
      onboardingDone: showOnboardingAgain ? false : _state.onboardingDone,
      clearEmail: true,
    );
    notifyListeners();
  }
}

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authNotifierProvider = ChangeNotifierProvider<AuthNotifier>((ref) {
  return AuthNotifier(ref.watch(authServiceProvider));
});
