import 'package:flutter/material.dart';
import '../data/game_invites_store.dart';
import '../data/notifications_store.dart';
import '../l10n/match_text.dart';
import '../models/app_notification.dart';
import '../services/haptics.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/gold_border.dart';
import '../widgets/perk_art.dart';
import '../widgets/profile_bits.dart';
import '../widgets/sparkle_burst.dart';
import '../widgets/states.dart';
import '../widgets/verification_widgets.dart';
import 'chat_screen.dart';
import 'game/truth_dare_screen.dart';
import 'likes_screen.dart';
import 'profile_detail_screen.dart';

/// Discover → bell. Special notifications (SuperCrush, match, game invite, Boost) are pinned
/// on top in gold-rimmed cards; everything else follows as plain activity cards.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  /// Marks [n] read and opens what it's about.
  static void _open(BuildContext context, AppNotification n) {
    Haptics.selection();
    notificationsStore.markRead(n);
    final p = n.profile;
    if (n.kind == NotificationKind.gameInvite && p != null) gameInvites.accept(p);
    final Widget? page = switch (n.kind) {
      NotificationKind.superCrush || NotificationKind.like => const LikesScreen(),
      NotificationKind.match || NotificationKind.message => p == null ? null : ChatScreen(profile: p),
      NotificationKind.gameInvite => p == null ? null : TruthDareScreen(partner: p, invitedByPartner: true),
      NotificationKind.profileView => p == null ? null : ProfileDetailScreen(profile: p),
      NotificationKind.boost || NotificationKind.verified || NotificationKind.tip => null,
    };
    if (page != null) Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: notificationsStore, builder: (context, _) {
    final l = context.l10n, special = notificationsStore.special, normal = notificationsStore.normal;
    return VerificationPage(title: l.notifications, children: [
      if (notificationsStore.isEmpty)
        EmptyState(icon: Icons.notifications_none_rounded, title: l.notificationsEmptyTitle,
            message: l.notificationsEmptyMessage)
      else ...[
        if (notificationsStore.hasUnread) Align(alignment: Alignment.centerRight, child: TextButton(
          onPressed: () { Haptics.light(); notificationsStore.markAllRead(); },
          style: TextButton.styleFrom(foregroundColor: AppColors.primary),
          child: Text(l.markAllRead, style: AppText.labelMedium.copyWith(color: AppColors.primary)))),
        if (special.isNotEmpty) ...[
          _SectionTitle(l.notificationsSpecial, special.length),
          for (final n in special) Padding(padding: const EdgeInsets.only(bottom: AppSpacing.mdSm),
            child: GoldPriceCard(
              borderRadius: AppRadius.card,
              padding: const EdgeInsets.all(AppSpacing.mdSm),
              onTap: () => _open(context, n),
              child: _NotificationRow(n))),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (normal.isNotEmpty) ...[
          _SectionTitle(l.notificationsActivity, normal.length),
          for (final n in normal) Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: GestureDetector(onTap: () => _open(context, n),
              child: AppCard(padding: const EdgeInsets.all(AppSpacing.mdSm), child: _NotificationRow(n)))),
        ],
      ],
    ]);
  });
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final int count;
  const _SectionTitle(this.title, this.count);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.mdSm),
    child: Row(children: [
      Flexible(child: Text(title, style: AppText.h4, overflow: TextOverflow.ellipsis)),
      const SizedBox(width: AppSpacing.sm),
      Text('$count', style: AppText.bodySmall),
    ]));
}

/// Picture, title, body and time; unread ones are bold with a ruby dot.
class _NotificationRow extends StatelessWidget {
  final AppNotification n;
  const _NotificationRow(this.n);

  @override
  Widget build(BuildContext context) => Row(children: [
    _Leading(n),
    const SizedBox(width: AppSpacing.mdSm),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(n.title, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: AppText.labelLarge.copyWith(fontSize: 15,
              color: n.read ? AppColors.muted : (n.special ? AppColors.primary : AppColors.text))),
      const SizedBox(height: 2),
      Text(n.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.bodySmall),
    ])),
    const SizedBox(width: AppSpacing.sm),
    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Text(_ago(n.time), style: AppText.labelSmall.copyWith(color: AppColors.muted)),
      const SizedBox(height: AppSpacing.sm),
      Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle,
          color: n.read ? Colors.transparent : AppColors.ruby)),
    ]),
  ]);

  /// "now", "5m", "3h", "2d".
  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'now';
    if (d.inHours < 1) return '${d.inMinutes}m';
    if (d.inDays < 1) return '${d.inHours}h';
    return '${d.inDays}d';
  }
}

/// The member's photo with a small badge for the kind — or, with no member, the kind's icon.
class _Leading extends StatelessWidget {
  final AppNotification n;
  const _Leading(this.n);

  static const _size = 52.0;

  @override
  Widget build(BuildContext context) {
    final p = n.profile;
    if (n.kind == NotificationKind.boost) {
      return Container(width: _size, height: _size, alignment: Alignment.center,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.secondary),
          child: const PerkArt(boostBoltAsset, size: 30));
    }
    if (p == null) {
      return Container(width: _size, height: _size,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.secondary),
          child: Icon(_icon(n.kind), color: AppColors.primary, size: 24));
    }
    return SizedBox.square(dimension: _size + 4, child: Stack(children: [
      Avatar(p.photos.first, size: _size),
      Positioned(right: 0, bottom: 0, child: n.kind == NotificationKind.superCrush
          ? const SuperCrushBadge(size: 22)
          : Container(width: 22, height: 22,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.primary,
                  border: Border.all(color: AppColors.card, width: 2)),
              child: Icon(_icon(n.kind), color: AppColors.onPrimary, size: 11))),
    ]));
  }

  static IconData _icon(NotificationKind k) => switch (k) {
    NotificationKind.match => Icons.favorite_rounded,
    NotificationKind.gameInvite => Icons.casino_rounded,
    NotificationKind.like => Icons.favorite_border_rounded,
    NotificationKind.message => Icons.chat_bubble_rounded,
    NotificationKind.profileView => Icons.visibility_rounded,
    NotificationKind.verified => Icons.verified_rounded,
    NotificationKind.tip => Icons.lightbulb_outline_rounded,
    NotificationKind.superCrush || NotificationKind.boost => Icons.star_rounded,
  };
}
