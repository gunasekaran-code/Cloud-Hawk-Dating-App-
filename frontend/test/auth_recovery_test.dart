import 'package:amour/l10n/app_localizations.dart';
import 'package:amour/screens/auth/forgot_password_screen.dart';
import 'package:amour/screens/auth/reset_password_screen.dart';
import 'package:amour/screens/auth/sign_in_screen.dart';
import 'package:amour/screens/auth/verify_email_screen.dart';
import 'package:amour/screens/onboarding/onboarding_flow.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(440, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales, home: home));
    await tester.pump();
  }

  testWidgets('verify email: wrong code shows the error, right code continues to onboarding', (tester) async {
    await pump(tester, const VerifyEmailScreen(email: 'guna@example.com'));
    expect(find.text('Check your email'), findsOneWidget);
    expect(find.textContaining('guna@example.com'), findsOneWidget);
    expect(find.text('Resend code in 30s'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '000000');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Wrong code. 4 tries left.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '482913');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(OnboardingFlow), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('verify email: resend unlocks after the countdown', (tester) async {
    await pump(tester, const VerifyEmailScreen(email: 'guna@example.com'));
    await tester.pump(const Duration(seconds: 31));
    expect(find.text('Resend code'), findsOneWidget);
    await tester.tap(find.text('Resend code'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('New code sent to guna@example.com'), findsOneWidget);
    expect(find.text('Resend code in 30s'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('forgot password: email → check your inbox', (tester) async {
    await pump(tester, const ForgotPasswordScreen(email: 'guna@example.com'));
    expect(find.text('Forgot your password?'), findsOneWidget);
    await tester.tap(find.text('Send reset link'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Check your inbox'), findsOneWidget);
    expect(find.textContaining('valid for 1 hour'), findsOneWidget);
  });

  testWidgets('sign in opens forgot password with the typed email', (tester) async {
    await pump(tester, const SignInScreen());
    await tester.enterText(find.byType(TextField).first, 'guna@example.com');
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    expect(find.widgetWithText(TextField, 'guna@example.com'), findsOneWidget);
  });

  testWidgets('reset password: mismatch is caught; success goes to sign in', (tester) async {
    await pump(tester, const ResetPasswordScreen(token: 'abc'));
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'NewPass123');
    await tester.enterText(fields.at(1), 'NewPass124');
    await tester.tap(find.text('Update password'));
    await tester.pump();
    expect(find.text('Passwords don’t match'), findsOneWidget);

    await tester.enterText(fields.at(1), 'NewPass123');
    await tester.tap(find.text('Update password'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Password updated — sign in with your new password'), findsOneWidget);
  });
}
