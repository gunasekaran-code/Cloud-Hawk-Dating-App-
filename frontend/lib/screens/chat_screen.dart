import 'package:flutter/material.dart';
import '../data/account_store.dart';
import '../data/game_invites_store.dart';
import '../data/match_engine.dart';
import '../data/mock.dart';
import '../services/haptics.dart';
import '../l10n/match_text.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/buttons.dart';
import '../widgets/glass_card.dart';
import '../widgets/icebreakers.dart';
import '../widgets/profile_bits.dart';
import '../widgets/states.dart';
import 'game/truth_dare_screen.dart';
import 'profile_detail_screen.dart';
import 'settings/safety_centre_screen.dart';

class ChatScreen extends StatefulWidget {
  final Profile profile;
  /// A fresh match: the chat starts empty, with icebreakers in place of history.
  final bool newMatch;
  const ChatScreen({super.key, required this.profile, this.newMatch = false});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}
class _ChatScreenState extends State<ChatScreen> {
  late final msgs = widget.newMatch ? <Message>[] : List<Message>.from(chatHistory);
  final ctrl = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() { ctrl.dispose(); _focus.dispose(); super.dispose(); }

  void _send() {
    if (ctrl.text.trim().isEmpty) return;
    Haptics.light();
    setState(() => msgs.add(Message(ctrl.text.trim(), true, 'now')));
    ctrl.clear();
  }

  // ---- Incoming Truth or Dare invite ----

  void _joinGame() {
    final p = widget.profile;
    Haptics.medium();
    gameInvites.accept(p);
    Navigator.push(context, MaterialPageRoute(builder: (_) => TruthDareScreen(partner: p, invitedByPartner: true)));
  }

  void _declineGame() {
    final p = widget.profile;
    Haptics.light();
    gameInvites.decline(p);
    showToast(context, context.l10n.gameInviteDeclined(p.name));
  }

  // ---- Safety menu: view profile, unmatch, block, report ----

  void _openSafetyMenu() {
    final p = widget.profile;
    Haptics.light();
    showModalBottomSheet(context: context, builder: (sheet) => _ChatSafetySheet(profile: p,
      onViewProfile: () { Navigator.pop(sheet); _viewProfile(); },
      onUnmatch: () { Navigator.pop(sheet); _unmatch(); },
      onBlock: () { Navigator.pop(sheet); _block(); },
      onReport: () { Navigator.pop(sheet); _report(); },
    ));
  }

  void _viewProfile() => Navigator.push(context,
      MaterialPageRoute(builder: (_) => ProfileDetailScreen(profile: widget.profile)));

  Future<void> _unmatch() async {
    final p = widget.profile, l = context.l10n;
    if (!await showConfirmDialog(context, title: l.unmatchTitle(p.name), message: l.unmatchMessage,
        confirm: l.unmatch, destructive: true) || !mounted) { return; }
    account.unmatch(p);
    _leaveChat(l.unmatchedToast(p.name));
  }

  Future<void> _block() async {
    final p = widget.profile, l = context.l10n;
    if (!await showConfirmDialog(context, title: l.blockTitle(p.name), message: l.blockMessage,
        confirm: l.block, destructive: true) || !mounted) { return; }
    account.block(p);
    _leaveChat(l.blockedToast(p.name));
  }

  /// Report, then offer to block as well — once they're reported you usually don't want them back.
  Future<void> _report() async {
    final p = widget.profile, l = context.l10n;
    if (!await showReportSheet(context, name: p.name) || !mounted) return;
    if (!await showConfirmDialog(context, title: l.alsoBlockTitle(p.name), message: l.alsoBlockMessage,
        confirm: l.block, cancel: l.notNow, destructive: true) || !mounted) { return; }
    account.block(p);
    _leaveChat(l.blockedToast(p.name));
  }

  /// The chat no longer exists for this person: back to the list with a confirmation.
  void _leaveChat(String message) {
    showToast(context, message, type: ToastType.success);
    Navigator.pop(context);
  }

  /// Puts an icebreaker in the composer so the user can make it their own before sending.
  void _useIcebreaker(String text) {
    ctrl.value = TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
    _focus.requestFocus();
  }
  @override
  Widget build(BuildContext context) {
    final p = widget.profile, l = context.l10n;
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: Row(children: [
        Avatar(p.photos.first, size: 36, online: p.online), const SizedBox(width: AppSpacing.mdSm),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.name, style: AppText.labelLarge),
          Text(p.online ? l.online : l.recentlyActive, style: AppText.labelSmall.copyWith(
              color: p.online ? AppColors.success : AppColors.muted))]),
      ]), centerTitle: false, actions: [
        AppIconButton(Icons.casino_outlined, tooltip: 'Play Truth or Dare with ${p.name}', onPressed: () {
          Haptics.light();
          // They already invited you: join their game rather than starting a second one.
          if (gameInvites.hasInviteFrom(p)) return _joinGame();
          Navigator.push(context, MaterialPageRoute(builder: (_) => TruthDareScreen(partner: p)));
        }),
        AppIconButton(Icons.more_vert_rounded, tooltip: l.more, onPressed: _openSafetyMenu),
        const SizedBox(width: AppSpacing.sm),
      ]),
      body: Column(children: [
        Expanded(child: msgs.isEmpty ? _NewMatchIntro(profile: p, onPick: _useIcebreaker)
            : ListView.builder(padding: const EdgeInsets.all(AppSpacing.page), itemCount: msgs.length,
          itemBuilder: (_, i) { final m = msgs[i];
            return Align(alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .75),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.mdSm),
                decoration: BoxDecoration(color: m.mine ? AppColors.primary : AppColors.glassStrong,
                  border: m.mine ? null : Border.all(color: AppColors.glassBorder),
                  borderRadius: BorderRadius.only(topLeft: const Radius.circular(AppRadius.card),
                    topRight: const Radius.circular(AppRadius.card),
                    bottomLeft: Radius.circular(m.mine ? AppRadius.card : AppRadius.small),
                    bottomRight: Radius.circular(m.mine ? AppRadius.small : AppRadius.card))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(m.text, style: AppText.bodyMedium.copyWith(color: m.mine ? AppColors.onPrimary : AppColors.text)),
                  const SizedBox(height: 2),
                  Text(m.time, style: AppText.labelSmall.copyWith(color: m.mine ? AppColors.secondary : AppColors.muted)),
                ]))); })),
        // Their pending Truth or Dare invite, pinned above the composer.
        ListenableBuilder(listenable: gameInvites, builder: (context, _) => AnimatedSize(
          duration: AppDurations.base, curve: Curves.easeOutCubic,
          child: gameInvites.hasInviteFrom(p)
              ? Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xs, AppSpacing.page, AppSpacing.xs),
                  child: _GameInviteCard(profile: p, onJoin: _joinGame, onDecline: _declineGame))
              : const SizedBox(width: double.infinity))),
        SafeArea(top: false, minimum: const EdgeInsets.only(bottom: AppSpacing.sm), child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xs, AppSpacing.page, 0),
          child: GlassCard(radius: AppRadius.pill, padding: const EdgeInsets.all(AppSpacing.xs), child: Row(children: [
            if (msgs.isNotEmpty) AppIconButton(Icons.lightbulb_outline_rounded, tooltip: l.icebreakers,
                color: AppColors.primary, onPressed: () => showIcebreakers(context, p, _useIcebreaker)),
            Expanded(child: TextField(controller: ctrl, focusNode: _focus, onSubmitted: (_) => _send(),
              style: AppText.bodyLarge, textCapitalization: TextCapitalization.sentences, minLines: 1, maxLines: 4,
              decoration: InputDecoration(hintText: msgs.isEmpty ? l.betterThanHey : l.message,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.mdSm),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.pill), borderSide: BorderSide.none)))),
            const SizedBox(width: AppSpacing.sm),
            AppIconButton(Icons.send_rounded, tooltip: l.send, color: AppColors.onPrimary,
                background: AppColors.primary, onPressed: _send),
          ])))),
      ]));
  }
}

/// Empty chat with a new match: who they are, how well you match, and openers to break the ice.
class _NewMatchIntro extends StatelessWidget {
  final Profile profile; final ValueChanged<String> onPick;
  const _NewMatchIntro({required this.profile, required this.onPick});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(AppSpacing.page), children: [
    const SizedBox(height: AppSpacing.md),
    Center(child: Avatar(profile.photos.first, size: 88, ring: true)),
    const SizedBox(height: AppSpacing.mdSm),
    Text(context.l10n.matchedWith(profile.name), style: AppText.h3, textAlign: TextAlign.center),
    const SizedBox(height: AppSpacing.sm),
    Center(child: CompatibilityPill(matchEngine.insight(profile).score)),
    const SizedBox(height: AppSpacing.xl),
    IcebreakerPanel(profile: profile, onPick: onPick),
  ]);
}

/// Chat ⋮ menu: who it's with, then View profile, Unmatch, Block and Report.
class _ChatSafetySheet extends StatelessWidget {
  final Profile profile;
  final VoidCallback onViewProfile, onUnmatch, onBlock, onReport;
  const _ChatSafetySheet({required this.profile, required this.onViewProfile, required this.onUnmatch,
      required this.onBlock, required this.onReport});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, p = profile;
    Widget item(IconData icon, String label, VoidCallback onTap, {Color color = AppColors.text}) => ListTile(
        leading: Icon(icon, color: color),
        title: Text(label, style: AppText.bodyLarge.copyWith(color: color)),
        onTap: onTap);
    return SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.sm),
        child: Row(children: [
          Avatar(p.photos.first, size: 44),
          const SizedBox(width: AppSpacing.mdSm),
          Expanded(child: Text(p.name, style: AppText.h4, overflow: TextOverflow.ellipsis)),
        ])),
      const Divider(height: 1),
      item(Icons.person_outline_rounded, l.viewProfile, onViewProfile),
      item(Icons.heart_broken_outlined, l.unmatchName(p.name), onUnmatch),
      item(Icons.block_rounded, l.blockName(p.name), onBlock),
      item(Icons.flag_outlined, l.reportName(p.name), onReport, color: AppColors.error),
      const SizedBox(height: AppSpacing.md),
    ]));
  }
}

/// "Ananya wants to play Truth or Dare" with Not now / Join.
class _GameInviteCard extends StatelessWidget {
  final Profile profile;
  final VoidCallback onJoin, onDecline;
  const _GameInviteCard({required this.profile, required this.onJoin, required this.onDecline});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return GlassCard(padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(width: 44, height: 44,
            decoration: const BoxDecoration(shape: BoxShape.circle,
                gradient: LinearGradient(colors: [AppColors.primary, AppColors.accent])),
            child: const Icon(Icons.casino_rounded, color: AppColors.onPrimary, size: 22)),
          const SizedBox(width: AppSpacing.mdSm),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.gameInviteTitle(profile.name), style: AppText.labelLarge),
            const SizedBox(height: 2),
            Text(l.gameInviteBody, style: AppText.bodySmall),
          ])),
        ]),
        const SizedBox(height: AppSpacing.sm),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          AppButton(l.notNow, variant: AppButtonVariant.ghost, expanded: false, onPressed: onDecline),
          const SizedBox(width: AppSpacing.sm),
          AppButton(l.join, icon: Icons.casino_rounded, expanded: false, onPressed: onJoin),
        ]),
      ]));
  }
}
