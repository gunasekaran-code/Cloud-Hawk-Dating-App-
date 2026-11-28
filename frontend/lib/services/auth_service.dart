import 'package:flutter/foundation.dart';
import '../config/api_config.dart';
import '../models/app_user.dart';
import '../models/auth_requests.dart';
import 'api/api_client.dart';
import 'api/api_exception.dart';

/// Sign-in, sign-up and session calls against the backend's `/auth/*` routes.
/// Every method throws [ApiException] on failure.
class AuthService {
  AuthService(this._api);

  static final instance = AuthService(ApiClient.instance);

  final ApiClient _api;

  /// The signed-in member, or null when signed out.
  final user = ValueNotifier<AppUser?>(null);

  Future<AppUser> signIn(SignInRequest request) async {
    if (ApiConfig.mockAuth) {
      // Existing member → straight into the app with demo data.
      final email = request.email.trim();
      return _mockUser(email: email, name: _nameFromEmail(email), onboarded: true);
    }
    return _setUser((await _api.post('/auth/login', request.toJson()))['user'])!;
  }

  /// Creates the account and signs in. The backend also emails a 6-digit verification code.
  Future<AppUser> register(RegisterRequest request) async {
    if (ApiConfig.mockAuth) {
      // New member → onboarding.
      return _mockUser(email: request.email.trim(), name: request.fullName.trim(), onboarded: false,
          emailVerified: false);
    }
    return _setUser((await _api.post('/auth/register', request.toJson()))['user'])!;
  }

  /// Returns the member of the current session, or null if not signed in.
  Future<AppUser?> currentSession() async {
    if (ApiConfig.mockAuth) return user.value;
    return _setUser((await _api.get('/auth/me'))['user']);
  }

  Future<void> signOut() async {
    if (ApiConfig.mockAuth) {
      user.value = null;
      return;
    }
    try {
      await _api.post('/auth/logout');
    } finally {
      _api.clearSession();
      user.value = null;
    }
  }

  // ---- Email verification (6-digit code emailed at sign-up) ----

  /// Confirms the email with the code. A wrong or expired code throws [ApiException]
  /// with a `code` field error and a message such as "Wrong code. 4 tries left."
  Future<AppUser> verifyEmailCode(String code) async {
    if (ApiConfig.mockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      // Demo rule: any 6 digits work except 000000.
      if (!RegExp(r'^\d{6}$').hasMatch(code) || code == '000000') {
        throw const ApiException(statusCode: 422, message: 'Wrong code. 4 tries left.', fields: {'code': 'Wrong code'});
      }
      return user.value = (user.value ?? _guest).copyWith(emailVerified: true);
    }
    return _setUser((await _api.post('/auth/verify-code', {'code': code}))['user'])!;
  }

  /// Emails a fresh code (rate-limited by the server).
  Future<void> resendVerification() async {
    if (ApiConfig.mockAuth) return Future<void>.delayed(const Duration(milliseconds: 600));
    await _api.post('/auth/resend-verification');
  }

  // ---- Forgot / reset password ----

  /// Emails a reset link. Always "succeeds", so it can't reveal which emails have accounts.
  Future<void> requestPasswordReset(String email) async {
    if (ApiConfig.mockAuth) return Future<void>.delayed(const Duration(milliseconds: 800));
    await _api.post('/auth/forgot', {'email': email.trim()});
  }

  /// Sets a new password using the token from the emailed link.
  Future<void> resetPassword(ResetPasswordRequest request) async {
    if (ApiConfig.mockAuth) return Future<void>.delayed(const Duration(milliseconds: 800));
    await _api.post('/auth/reset', request.toJson());
  }

  static const _guest = AppUser(id: 0, email: '', fullName: '', displayName: '', emailVerified: false,
      onboarded: false, onboardingStep: 0);

  /// Permanently deletes the account after checking [DeleteAccountRequest.password].
  /// A wrong password throws [ApiException] with a `password` field error.
  Future<void> deleteAccount(DeleteAccountRequest request) async {
    if (ApiConfig.mockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      // Demo rule: any password of 8+ characters is "correct".
      if (request.password.length < 8) {
        throw const ApiException(statusCode: 422, message: 'Password is incorrect',
            fields: {'password': 'Incorrect password'});
      }
      user.value = null;
      return;
    }
    await _api.post('/auth/delete', request.toJson());
    _api.clearSession();
    user.value = null;
  }

  /// Fake member for [ApiConfig.mockAuth], after a short pause so loading spinners show.
  Future<AppUser> _mockUser({required String email, required String name, required bool onboarded,
      bool emailVerified = true}) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return user.value = AppUser(id: 1, email: email, fullName: name, displayName: name,
        emailVerified: emailVerified, onboarded: onboarded, onboardingStep: onboarded ? 99 : 0);
  }

  /// "guna.sekaran@x.com" → "Guna".
  static String _nameFromEmail(String email) {
    final first = email.split('@').first.split(RegExp(r'[._\-+0-9]')).firstWhere((s) => s.isNotEmpty,
        orElse: () => 'Guest');
    return first[0].toUpperCase() + first.substring(1).toLowerCase();
  }

  AppUser? _setUser(Object? json) =>
      user.value = json is Map<String, dynamic> ? AppUser.fromJson(json) : null;
}

final authService = AuthService.instance;
