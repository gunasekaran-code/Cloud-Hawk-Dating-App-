import 'package:flutter/material.dart';
import '../data/likes_store.dart';
import '../data/match_engine.dart';
import '../data/mock.dart';
import '../l10n/match_text.dart';
import '../services/haptics.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/gold_border.dart';
import '../widgets/perk_art.dart';
import '../widgets/profile_bits.dart';
import '../widgets/sparkle_burst.dart';
import '../widgets/states.dart';
import '../widgets/verification_widgets.dart';
import 'app_shell.dart';
import 'match_screen.dart';
import 'profile_detail_screen.dart';

/// Matches → Likes: everyone who liked the user. SuperCrushes are pinned on top in glowing
/// gold-rimmed cards; liking anyone back is an instant match.
class LikesScreen extends StatelessWidget {
  const LikesScreen({super.key});

  static Future<void> _likeBack(BuildContext context, IncomingLike like) async {
    likesStore.resolve(like.profile);
    matchEngine.record(like.profile, MatchSignal.like);
    // The full-screen "It's a Match!" is for SuperCrushes; a normal like-back just confirms.
    if (!like.superCrush) {
      Haptics.success();
      showToast(context, context.l10n.matchedWith(like.profile.name), type: ToastType.success);
      return;
    }
    final keepDiscovering = await openMatch(context, like.profile, superCrush: SuperCrushBy.them);
    if (keepDiscovering == true && context.mounted) {
      Navigator.pop(context);
      shellTab.value = 0;
    }
  }

  static void _pass(IncomingLike like) {
    Haptics.light();
    likesStore.resolve(like.profile);
    matchEngine.record(like.profile, MatchSignal.skip);
  }

  static void _open(BuildContext context, Profile p) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileDetailScreen(profile: p)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: likesStore, builder: (context, _) {
    final l = context.l10n, crushes = likesStore.superCrushes, likes = likesStore.likes;
    return VerificationPage(title: l.likesTitle, children: [
      if (likesStore.count == 0)
        EmptyState(icon: Icons.favorite_border_rounded, title: l.noLikesTitle, message: l.noLikesMessage)
      else ...[
        Text(l.likesYouCount(likesStore.count), style: AppText.displaySmall),
        const SizedBox(height: AppSpacing.xs),
        Text(l.likesHint, style: AppText.bodyMedium.copyWith(color: AppColors.muted)),
      ],
      if (crushes.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xl),
        _SectionHeader(leading: const PerkArt(superCrushStarAsset, size: 22), title: l.superCrushesSection,
            count: crushes.length, highlight: true),
        const SizedBox(height: AppSpacing.mdSm),
        for (final c in crushes) Padding(padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: _SuperCrushCard(c, onTap: () => _open(context, c.profile),
              onLike: () => _likeBack(context, c), onPass: () => _pass(c))),
      ],
      if (likes.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.md),
        _SectionHeader(leading: const Icon(Icons.favorite_rounded, size: 20, color: AppColors.accent),
            title: l.likedYou, count: likes.length),
        const SizedBox(height: AppSpacing.mdSm),
        LayoutBuilder(builder: (context, box) {
          const gap = AppSpacing.mdSm;
          final cols = (box.maxWidth / 180).floor().clamp(2, 4);
          final w = (box.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (final like in likes) SizedBox(width: w, height: w / .72, child: _LikeTile(like,
                onTap: () => _open(context, like.profile),
                onLike: () => _likeBack(context, like), onPass: () => _pass(like))),
          ]);
        }),
      ],
    ]);
  });
}

class _SectionHeader extends StatelessWidget {
  final Widget leading; final String title; final int count; final bool highlight;
  const _SectionHeader({required this.leading, required this.title, required this.count, this.highlight = false});
  @override
  Widget build(BuildContext context) => Row(children: [
    leading,
    const SizedBox(width: AppSpacing.sm),
    Flexible(child: Text(title, style: AppText.h4, overflow: TextOverflow.ellipsis)),
    const SizedBox(width: AppSpacing.sm),
    Container(padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.pill),
          color: highlight ? null : AppColors.secondary,
          gradient: highlight ? const LinearGradient(colors: [AppColors.accent, AppColors.ruby]) : null),
      child: Text('$count', style: AppText.labelSmall.copyWith(
          color: highlight ? AppColors.onPrimary : AppColors.primary))),
  ]);
}

/// Full-width SuperCrush card: gold rim, a slow ruby glow, the star ribbon and quick actions.
class _SuperCrushCard extends StatefulWidget {
  final IncomingLike like; final VoidCallback onTap, onLike, onPass;
  const _SuperCrushCard(this.like, {required this.onTap, required this.onLike, required this.onPass});
  @override
  State<_SuperCrushCard> createState() => _SuperCrushCardState();
}

class _SuperCrushCardState extends State<_SuperCrushCard> with SingleTickerProviderStateMixin {
  late final _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _glow..stop()..value = .5;
    } else if (!_glow.isAnimating) {
      _glow.repeat(reverse: true);
    }
  }

  @override
  void dispose() { _glow.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = widget.like.profile, l = context.l10n;
    const border = 2.5;
    return AnimatedBuilder(animation: _glow, builder: (_, child) => DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.card), boxShadow: [
          BoxShadow(color: AppColors.ruby.withValues(alpha: .14 + .16 * _glow.value),
              blurRadius: 18 + 14 * _glow.value, offset: const Offset(0, 6)),
        ]),
        child: child),
      child: CustomPaint(
        foregroundPainter: const GradientBorderPainter(radius: AppRadius.card, width: border,
            colors: GoldPriceCard.defaultGradient, background: Colors.transparent),
        child: Padding(padding: const EdgeInsets.all(border), child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card - border),
          child: SizedBox(height: 236, child: Material(type: MaterialType.transparency, child: InkWell(
            onTap: widget.onTap,
            child: Stack(fit: StackFit.expand, children: [
              AppImage(p.photos.first),
              const _Scrim(),
              Positioned(top: AppSpacing.mdSm, left: AppSpacing.mdSm, child: _Ribbon(l.superCrushedYou)),
              Positioned(left: AppSpacing.md, right: AppSpacing.md, bottom: AppSpacing.md, child: Row(
                crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: _NameBlock(p, large: true)),
                  const SizedBox(width: AppSpacing.sm),
                  _RoundAction(Icons.close_rounded, l.pass, onTap: widget.onPass),
                  const SizedBox(width: AppSpacing.sm),
                  _RoundAction(Icons.favorite_rounded, l.likeBack, onTap: widget.onLike, primary: true, size: 52),
                ])),
            ]))))))));
  }
}

class _LikeTile extends StatelessWidget {
  final IncomingLike like; final VoidCallback onTap, onLike, onPass;
  const _LikeTile(this.like, {required this.onTap, required this.onLike, required this.onPass});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.card), boxShadow: AppShadows.card),
      child: ClipRRect(borderRadius: BorderRadius.circular(AppRadius.card), child: Material(
        type: MaterialType.transparency, child: InkWell(onTap: onTap, child: Stack(fit: StackFit.expand, children: [
          AppImage(like.profile.photos.first),
          const _Scrim(),
          Positioned(left: AppSpacing.mdSm, right: AppSpacing.mdSm, bottom: AppSpacing.mdSm,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _NameBlock(like.profile),
              const SizedBox(height: AppSpacing.sm),
              Row(children: [
                Expanded(child: _RoundAction(Icons.close_rounded, l.pass, onTap: onPass, size: 36)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: _RoundAction(Icons.favorite_rounded, l.likeBack, onTap: onLike, primary: true, size: 36)),
              ]),
            ])),
        ])))));
  }
}

class _Scrim extends StatelessWidget {
  const _Scrim();
  @override
  Widget build(BuildContext context) => const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.35, 1],
          colors: [Colors.transparent, Color(0xD9241C1E)]))));
}

class _NameBlock extends StatelessWidget {
  final Profile p; final bool large;
  const _NameBlock(this.p, {this.large = false});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
    children: [
      Row(children: [
        Flexible(child: Text('${p.name}, ${p.age}', maxLines: 1, overflow: TextOverflow.ellipsis,
            style: (large ? AppText.h2 : AppText.h4).copyWith(color: AppColors.onPrimary))),
        if (p.verified) ...[const SizedBox(width: AppSpacing.xs), VerifiedBadge(size: large ? 20 : 16)],
      ]),
      Text(large ? '${p.job} · ${context.l10n.kmAway(p.distanceKm)}' : p.job, maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: (large ? AppText.bodyMedium : AppText.labelSmall).copyWith(color: AppColors.secondary)),
    ]);
}

/// Star-and-text ribbon that marks a SuperCrush.
class _Ribbon extends StatelessWidget {
  final String text;
  const _Ribbon(this.text);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.xs, AppSpacing.mdSm, AppSpacing.xs),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.pill), boxShadow: AppShadows.elevated,
        gradient: const LinearGradient(colors: [AppColors.accent, AppColors.ruby])),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      const SuperCrushBadge(size: 24),
      const SizedBox(width: AppSpacing.sm),
      Text(text, style: AppText.labelMedium.copyWith(color: AppColors.onPrimary)),
    ]));
}

/// Pass (frosted) or like-back (filled) button over a photo.
class _RoundAction extends StatelessWidget {
  final IconData icon; final String label; final VoidCallback onTap; final bool primary; final double size;
  const _RoundAction(this.icon, this.label, {required this.onTap, this.primary = false, this.size = 44});
  @override
  Widget build(BuildContext context) => Tooltip(message: label, child: Semantics(button: true, label: label,
    child: Material(
      color: primary ? AppColors.primary : AppColors.glassStrong,
      shape: const StadiumBorder(),
      elevation: 0,
      child: InkWell(customBorder: const StadiumBorder(), onTap: onTap,
        child: SizedBox(width: size, height: size,
            child: Icon(icon, size: size * .48, color: primary ? AppColors.onPrimary : AppColors.text))))));
}
