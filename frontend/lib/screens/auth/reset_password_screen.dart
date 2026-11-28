import 'package:flutter/material.dart';
import '../../l10n/match_text.dart';
import '../../models/auth_requests.dart';
import '../../services/api/api_exception.dart';
import '../../services/auth_service.dart';
import '../../services/haptics.dart';
import '../../theme/tokens.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import '../../widgets/states.dart';
import 'auth_scaffold.dart';
import 'forgot_password_screen.dart';
import 'sign_in_screen.dart';

/// Opened from the emailed reset link (`/reset-password?token=…`): choose a new password,
/// then sign in with it.
class ResetPasswordScreen extends StatefulWidget {
  final String token;
  const ResetPasswordScreen({super.key, required this.token});
  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final pass = TextEditingController(), confirm = TextEditingController();
  String? passErr, confirmErr;
  bool loading = false;

  @override
  void dispose() { pass.dispose(); confirm.dispose(); super.dispose(); }

  void _toSignIn() => Navigator.pushAndRemoveUntil(context,
      MaterialPageRoute(builder: (_) => const SignInScreen()), (_) => false);

  Future<void> _submit() async {
    final l = context.l10n;
    setState(() {
      passErr = pass.text.length >= 8 ? null : l.errPassword;
      confirmErr = confirm.text == pass.text ? null : l.errPasswordMismatch;
    });
    if (passErr != null || confirmErr != null) { Haptics.error(); return; }
    setState(() => loading = true);
    try {
      await authService.resetPassword(ResetPasswordRequest(token: widget.token, password: pass.text));
      if (!mounted) return;
      showToast(context, l.passwordUpdatedToast, type: ToastType.success);
      _toSignIn();
    } on ApiException catch (e) {
      if (!mounted) return;
      Haptics.error();
      setState(() { loading = false; passErr = e.fields['password']; });
      // Expired or already-used link, offline…
      if (e.fields.isEmpty) {
        showToast(context, e.message ?? (e.isNetwork ? l.errNetwork : l.errServer), type: ToastType.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AuthScaffold(
      title: l.resetTitle,
      subtitle: l.resetSubtitle,
      form: [
        AppInput(label: l.newPassword, hint: l.passwordHint, controller: pass, error: passErr,
            obscure: true, prefix: Icons.lock_outline_rounded),
        const SizedBox(height: AppSpacing.lg),
        AppInput(label: l.confirmPassword, hint: l.confirmPasswordHint, controller: confirm, error: confirmErr,
            obscure: true, prefix: Icons.lock_outline_rounded),
        const SizedBox(height: AppSpacing.xl),
        AppButton(l.updatePassword, loading: loading, onPressed: _submit),
      ],
      footer: AuthSwitchLink(question: l.linkExpired, action: l.requestNewLink,
          onTap: () => Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()))),
    );
  }
}
