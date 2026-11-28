import 'package:flutter/material.dart';
import '../../l10n/match_text.dart';
import '../../services/api/api_exception.dart';
import '../../services/auth_service.dart';
import '../../services/haptics.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import '../../widgets/states.dart';
import 'auth_scaffold.dart';

/// Sign in → Forgot password: enter your email, then "Check your inbox" for the reset link.
class ForgotPasswordScreen extends StatefulWidget {
  /// Pre-fills the email typed on Sign in.
  final String email;
  const ForgotPasswordScreen({super.key, this.email = ''});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final email = TextEditingController(text: widget.email);
  String? emailErr;
  bool loading = false, sent = false;

  @override
  void dispose() { email.dispose(); super.dispose(); }

  Future<void> _send() async {
    final l = context.l10n;
    setState(() => emailErr = email.text.contains('@') ? null : l.errEmail);
    if (emailErr != null) { Haptics.error(); return; }
    setState(() => loading = true);
    try {
      await authService.requestPasswordReset(email.text);
      if (!mounted) return;
      if (sent) showToast(context, l.resetLinkResent, type: ToastType.success);
      setState(() { loading = false; sent = true; });
    } on ApiException catch (e) {
      if (!mounted) return;
      Haptics.error();
      setState(() => loading = false);
      showToast(context, e.message ?? (e.isNetwork ? l.errNetwork : l.errServer), type: ToastType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final backToSignIn = AuthSwitchLink(question: l.rememberedPassword, action: l.backToSignIn,
        onTap: () => Navigator.maybePop(context));
    if (sent) {
      return AuthScaffold(
        title: l.resetSentTitle,
        subtitle: l.resetSentSubtitle(email.text.trim()),
        form: [
          AppButton(l.backToSignIn, onPressed: () => Navigator.maybePop(context)),
          const SizedBox(height: AppSpacing.mdSm),
          AppButton(l.resendLink, variant: AppButtonVariant.outline, loading: loading, onPressed: _send),
        ],
        footer: Text(l.checkSpam, textAlign: TextAlign.center,
            style: AppText.bodyMedium.copyWith(color: AppColors.muted)),
      );
    }
    return AuthScaffold(
      title: l.forgotTitle,
      subtitle: l.forgotSubtitle,
      form: [
        AppInput(label: l.email, hint: 'you@example.com', controller: email, error: emailErr,
            keyboard: TextInputType.emailAddress, prefix: Icons.mail_outline_rounded),
        const SizedBox(height: AppSpacing.xl),
        AppButton(l.sendResetLink, loading: loading, onPressed: _send),
      ],
      footer: backToSignIn,
    );
  }
}
