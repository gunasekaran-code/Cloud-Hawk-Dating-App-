import 'dart:async';
import 'package:flutter/material.dart';
import '../../data/account_store.dart';
import '../../l10n/match_text.dart';
import '../../services/api/api_exception.dart';
import '../../services/auth_service.dart';
import '../../services/haptics.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/settings_widgets.dart';
import '../../widgets/states.dart';
import '../app_shell.dart';
import '../onboarding/onboarding_flow.dart';
import 'auth_scaffold.dart';

/// After sign-up (or signing in unverified): enter the 6-digit code emailed to [email].
/// Continues to onboarding, or straight into the app when [onboarded].
class VerifyEmailScreen extends StatefulWidget {
  final String email;
  final bool onboarded;
  const VerifyEmailScreen({super.key, required this.email, this.onboarded = false});
  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static const _resendAfter = 30;
  String code = '';
  String? codeErr;
  bool loading = false, resending = false;
  int wait = _resendAfter;
  Timer? timer;

  @override
  void initState() { super.initState(); _startTimer(); }
  @override
  void dispose() { timer?.cancel(); super.dispose(); }

  void _startTimer() {
    timer?.cancel();
    setState(() => wait = _resendAfter);
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (wait <= 1) t.cancel();
      if (mounted) setState(() => wait--);
    });
  }

  Future<void> _verify() async {
    final l = context.l10n;
    if (code.length < 6) { Haptics.error(); setState(() => codeErr = l.errCode); return; }
    if (loading) return;
    setState(() { loading = true; codeErr = null; });
    try {
      final user = await authService.verifyEmailCode(code);
      if (!mounted) return;
      account.signIn(email: widget.email, verified: user.emailVerified);
      showToast(context, l.emailVerifiedToast, type: ToastType.success);
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
          builder: (_) => widget.onboarded ? const AppShell() : const OnboardingFlow()), (_) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      Haptics.error();
      setState(() { loading = false; if (e.fields.containsKey('code')) codeErr = e.message ?? l.errCode; });
      if (!e.fields.containsKey('code')) {
        showToast(context, e.message ?? (e.isNetwork ? l.errNetwork : l.errServer), type: ToastType.error);
      }
    }
  }

  Future<void> _resend() async {
    final l = context.l10n;
    setState(() => resending = true);
    try {
      await authService.resendVerification();
      if (!mounted) return;
      showToast(context, l.codeResent(widget.email), type: ToastType.success);
      _startTimer();
    } on ApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message ?? (e.isNetwork ? l.errNetwork : l.errServer), type: ToastType.error);
    } finally {
      if (mounted) setState(() => resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AuthScaffold(
      title: l.verifyEmailTitle,
      subtitle: l.verifyEmailSubtitle(widget.email),
      form: [
        CodeInput(error: codeErr != null,
            onChanged: (v) => setState(() { code = v; codeErr = null; }),
            onCompleted: (_) => _verify()),
        if (codeErr != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(codeErr!, style: AppText.bodySmall.copyWith(color: AppColors.error), textAlign: TextAlign.center),
        ],
        const SizedBox(height: AppSpacing.xl),
        AppButton(l.verifyEmailButton, loading: loading, onPressed: _verify),
        const SizedBox(height: AppSpacing.sm),
        Center(child: wait > 0
            ? Padding(padding: const EdgeInsets.symmetric(vertical: AppSpacing.mdSm),
                child: Text(l.resendCodeIn(wait), style: AppText.labelMedium.copyWith(color: AppColors.muted)))
            : TextButton(onPressed: resending ? null : _resend,
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: Text(l.resendCode, style: AppText.labelMedium.copyWith(color: AppColors.primary)))),
      ],
      footer: Text(l.checkSpam, textAlign: TextAlign.center,
          style: AppText.bodyMedium.copyWith(color: AppColors.muted)),
    );
  }
}
