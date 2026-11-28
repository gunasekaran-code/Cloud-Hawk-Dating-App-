import 'package:flutter/material.dart';
import '../data/account_store.dart';
import '../data/likes_store.dart';
import '../data/mock.dart';
import '../l10n/match_text.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/gold_border.dart';
import '../widgets/perk_art.dart';
import '../widgets/profile_bits.dart';
import '../widgets/sparkle_burst.dart';
import '../widgets/skeletons.dart';
import 'chat_screen.dart';
import 'likes_screen.dart';

class MatchesScreen extends StatelessWidget {
  final bool chatsOnly;
  const MatchesScreen({super.key, this.chatsOnly = false});
  void _open(BuildContext c, Profile p, {bool newMatch = false}) =>
      Navigator.push(c, MaterialPageRoute(builder: (_) => ChatScreen(profile: p, newMatch: newMatch)));
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: account, builder: (context, _) {
    final l = context.l10n;
    // Unmatched or blocked people drop out of both lists.
    final people = profiles.where((p) => !account.hides(p)).toList();
    return SafeArea(bottom: false, child: Column(children: [
    Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.all(AppSpacing.page),
        child: Text(chatsOnly ? l.tabChats : l.tabMatches, style: AppText.h1))),
    Expanded(child: SkeletonLoader(skeleton: MatchesSkeleton(chatsOnly: chatsOnly), child: ListView(children: [
    if (!chatsOnly) ...[
      const _LikesBanner(),
      Padding(padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Text(l.newMatches, style: AppText.labelLarge.copyWith(color: AppColors.muted))),
      const SizedBox(height: AppSpacing.mdSm),
      SizedBox(height: 100, child: ListView.separated(scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        itemCount: people.length, separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (c, i) => GestureDetector(onTap: () => _open(c, people[i], newMatch: true), child: Column(children: [
          Avatar(people[i].photos.first, size: 64, ring: true, online: people[i].online),
          const SizedBox(height: AppSpacing.xs),
          Text(people[i].name, style: AppText.labelMedium)])))),
      const SizedBox(height: AppSpacing.lg),
      Padding(padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Text(l.conversations, style: AppText.labelLarge.copyWith(color: AppColors.muted))),
    ],
    for (final p in people.take(3))
      ListTile(onTap: () => _open(context, p),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.page, vertical: AppSpacing.xs),
        leading: Avatar(p.photos.first, size: 52, online: p.online),
        title: Text(p.name, style: AppText.labelLarge),
        subtitle: Text(chatHistory.last.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodySmall),
        trailing: Text(chatHistory.last.time, style: AppText.labelSmall.copyWith(color: AppColors.muted))),
  ]))),
  ]));
  });
}

/// Entry to Likes: who's waiting, SuperCrushes first and called out in gold.
class _LikesBanner extends StatelessWidget {
  const _LikesBanner();
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: likesStore, builder: (context, _) {
    if (likesStore.count == 0) return const SizedBox.shrink();
    final l = context.l10n, crushes = likesStore.superCrushes.length;
    final faces = [...likesStore.superCrushes, ...likesStore.likes].take(3).toList();
    const face = 44.0, overlap = 28.0;
    return Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.lg),
      child: CustomPaint(
        painter: GradientBorderPainter(radius: AppRadius.card, width: 1.5, background: AppColors.glassStrong,
            colors: crushes > 0 ? GoldPriceCard.defaultGradient : const [AppColors.border, AppColors.border]),
        child: Material(type: MaterialType.transparency, child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LikesScreen())),
          child: Padding(padding: const EdgeInsets.all(AppSpacing.mdSm), child: Row(children: [
            SizedBox(width: face + overlap * (faces.length - 1) + 4, height: face + 6, child: Stack(children: [
              for (var k = faces.length - 1; k >= 0; k--)
                Positioned(left: overlap * k, top: 0, child: Avatar(faces[k].profile.photos.first, size: face, ring: true)),
              if (crushes > 0) const Positioned(left: face - 16, bottom: 0, child: SuperCrushBadge(size: 22)),
            ])),
            const SizedBox(width: AppSpacing.mdSm),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.likesYouCount(likesStore.count), style: AppText.labelLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              if (crushes > 0)
                Row(children: [
                  const PerkArt(superCrushStarAsset, size: 16),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(child: Text(l.superCrushesWaiting(crushes), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: AppText.labelMedium.copyWith(color: AppColors.ruby))),
                ])
              else
                Text(l.likesHint, style: AppText.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            ])),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ]))))));
  });
}
