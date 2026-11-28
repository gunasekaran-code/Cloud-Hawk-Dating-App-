import 'package:flutter/foundation.dart';

/// The signed-in member as returned by `/auth/login`, `/auth/register` and `/auth/me`
/// (the backend's `ProfileController::loadOwn`). Only the fields the app uses so far.
@immutable
class AppUser {
  final int id;
  final String email, fullName, displayName;
  final bool emailVerified, onboarded;
  final int onboardingStep;
  final String? language;

  const AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.displayName,
    required this.emailVerified,
    required this.onboarded,
    required this.onboardingStep,
    this.language,
  });

  AppUser copyWith({bool? emailVerified, bool? onboarded}) => AppUser(
        id: id, email: email, fullName: fullName, displayName: displayName,
        emailVerified: emailVerified ?? this.emailVerified, onboarded: onboarded ?? this.onboarded,
        onboardingStep: onboardingStep, language: language);

  factory AppUser.fromJson(Map<String, dynamic> j) {
    final fullName = j['full_name'] as String? ?? '';
    return AppUser(
      id: (j['id'] as num).toInt(),
      email: j['email'] as String? ?? '',
      fullName: fullName,
      displayName: j['display_name'] as String? ?? fullName,
      emailVerified: j['email_verified'] == true,
      onboarded: j['onboarded'] == true,
      onboardingStep: (j['onboarding_step'] as num?)?.toInt() ?? 0,
      language: j['language'] as String?,
    );
  }
}
