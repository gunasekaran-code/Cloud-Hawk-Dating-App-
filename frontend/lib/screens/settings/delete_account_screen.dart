import 'package:flutter/material.dart';
import '../../data/app_reset.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/match_text.dart';
import '../../models/auth_requests.dart';
import '../../services/api/api_exception.dart';
import '../../services/auth_service.dart';
import '../../services/haptics.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import '../../widgets/onboarding_widgets.dart';
import '../../widgets/profile_bits.dart';
import '../../widgets/states.dart';
import '../../widgets/verification_widgets.dart';
import '../welcome_screen.dart';

/// Exit-survey answers. [key] is what the server receives.
enum LeaveReason {
  metSomeone('met_someone', '💞'),
  needBreak('need_break', '⏸️'),
  noMatches('no_matches', '🔍'),
  badExperience('bad_experience', '😕'),
  privacy('privacy', '🔒'),
  other('other', '💬');

  final String key, emoji;
  const LeaveReason(this.key, this.emoji);

  String label(AppLocalizations l) => switch (this) {
    metSomeone => l.deleteReasonMetSomeone,
    needBreak => l.deleteReasonBreak,
    noMatches => l.deleteReasonNoMatches,
    badExperience => l.deleteReasonBadExperience,
    privacy => l.deleteReasonPrivacy,
    other => l.deleteReasonOther,
  };
}

/// Settings → Delete account, in two steps:
/// 1. why are you leaving (optional),
/// 2. what you'll lose + password to confirm.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});
  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _details = TextEditingController(), _password = TextEditingController();
  LeaveReason? _reason;
  bool _confirming = false, _deleting = false;
  String? _passwordError;

  @override
  void dispose() { _details.dispose(); _password.dispose(); super.dispose(); }

  void _pickReason(LeaveReason r) {
    Haptics.selection();
    setState(() => _reason = _reason == r ? null : r);
  }

  void _toConfirm() {
    Haptics.light();
    FocusScope.of(context).unfocus();
    setState(() => _confirming = true);
  }

  Future<void> _delete() async {
    final l = context.l10n;
    FocusScope.of(context).unfocus();
    setState(() { _deleting = true; _passwordError = null; });
    try {
      await authService.deleteAccount(DeleteAccountRequest(
          password: _password.text, reason: _reason?.key, details: _details.text));
      if (!mounted) return;
      clearSignedInData();
      showToast(context, l.accountDeletedToast, type: ToastType.success);
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const WelcomeScreen()), (_) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      Haptics.error();
      setState(() {
        _deleting = false;
        if (e.fields.containsKey('password')) _passwordError = l.errPasswordIncorrect;
      });
      if (!e.fields.containsKey('password')) {
        showToast(context, e.message ?? (e.isNetwork ? l.errNetwork : l.errServer), type: ToastType.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PopScope(
      // Back on step 2 returns to step 1 instead of leaving.
      canPop: !_confirming && !_deleting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_deleting) setState(() => _confirming = false);
      },
      child: _confirming ? _confirmStep(l) : _reasonStep(l),
    );
  }

  Widget _reasonStep(AppLocalizations l) => VerificationPage(
    title: l.deleteAccount,
    actions: [AppButton(l.continueLabel, onPressed: _toConfirm)],
    children: [
      Text(l.deleteWhyTitle, style: AppText.h2),
      const SizedBox(height: AppSpacing.xs),
      Text(l.deleteWhySubtitle, style: AppText.bodyMedium.copyWith(color: AppColors.muted)),
      const SizedBox(height: AppSpacing.lg),
      for (final r in LeaveReason.values)
        ChoiceTile(label: r.label(l), emoji: r.emoji, selected: _reason == r, onTap: () => _pickReason(r)),
      const SizedBox(height: AppSpacing.md),
      AppInput(label: l.deleteDetailsLabel, hint: l.deleteDetailsHint, controller: _details),
    ],
  );

  Widget _confirmStep(AppLocalizations l) => VerificationPage(
    title: l.deleteAccount,
    actions: [ListenableBuilder(listenable: _password, builder: (context, _) => AppButton(l.deleteForever,
        icon: Icons.delete_outline_rounded, color: AppColors.error, loading: _deleting,
        onPressed: _password.text.isEmpty || _deleting ? null : _delete))],
    children: [
      Text(l.deleteConfirmTitle, style: AppText.h2),
      const SizedBox(height: AppSpacing.xs),
      Text(l.deleteConfirmSubtitle, style: AppText.bodyMedium.copyWith(color: AppColors.muted)),
      const SizedBox(height: AppSpacing.lg),
      AppCard(child: Column(children: [
        _Loss(Icons.favorite_border_rounded, l.deleteLoseMatches),
        const SizedBox(height: AppSpacing.mdSm),
        _Loss(Icons.photo_library_outlined, l.deleteLoseProfile),
        const SizedBox(height: AppSpacing.mdSm),
        _Loss(Icons.star_border_rounded, l.deleteLosePerks),
      ])),
      const SizedBox(height: AppSpacing.xl),
      Text(l.deletePasswordHint, style: AppText.labelLarge),
      const SizedBox(height: AppSpacing.sm),
      AppInput(label: l.password, hint: l.passwordHint, controller: _password, obscure: true,
          prefix: Icons.lock_outline_rounded, error: _passwordError, enabled: !_deleting),
    ],
  );
}

class _Loss extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Loss(this.icon, this.text);
  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, size: 20, color: AppColors.error),
    const SizedBox(width: AppSpacing.mdSm),
    Expanded(child: Text(text, style: AppText.bodyMedium)),
  ]);
}
