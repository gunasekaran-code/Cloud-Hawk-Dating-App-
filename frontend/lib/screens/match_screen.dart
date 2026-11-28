import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../data/match_engine.dart';
import '../data/mock.dart';
import '../data/profile_store.dart';
import '../l10n/match_text.dart';
import '../services/haptics.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/buttons.dart';
import '../widgets/content_frame.dart';
import '../widgets/gold_border.dart';
import '../widgets/perk_art.dart';
import '../widgets/photo_grid.dart';
import '../widgets/profile_bits.dart';
import '../widgets/sparkle_burst.dart';
import 'chat_screen.dart';

/// Who sent the SuperCrush behind a match, if anyone.
enum SuperCrushBy { you, them }

/// Fades the match screen in over the current page. Completes with true when the user taps
/// Keep Discovering, so a caller other than Discover can take them back there.
Future<bool?> openMatch(BuildContext context, Profile profile, {SuperCrushBy? superCrush}) {
  Haptics.success();
  return Navigator.push(context, PageRouteBuilder<bool>(
    opaque: false,
    transitionDuration: AppDurations.slow,
    pageBuilder: (_, a, __) => FadeTransition(opacity: a, child: MatchScreen(profile: profile, superCrush: superCrush))));
}

class MatchScreen extends StatefulWidget {
  final Profile profile;
  final SuperCrushBy? superCrush;
  const MatchScreen({super.key, required this.profile, this.superCrush});
  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> with TickerProviderStateMixin {
  /// The entrance: photos swing in, the medallion pops with a burst, then the words and buttons.
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  /// Hearts drifting up behind everything, and the medallion's heartbeat.
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 8));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.isAnimating || _intro.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
    } else {
      _intro.forward();
      _loop.repeat();
    }
  }

  @override
  void dispose() { _intro.dispose(); _loop.dispose(); super.dispose(); }

  Animation<double> _at(double from, double to, [Curve curve = Curves.easeOutCubic]) =>
      CurvedAnimation(parent: _intro, curve: Interval(from, to, curve: curve));

  Widget _stage(double from, double to, Widget child) {
    final a = _at(from, to);
    return FadeTransition(opacity: a, child: SlideTransition(
        position: Tween(begin: const Offset(0, .3), end: Offset.zero).animate(a), child: child));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile, l = context.l10n, m = matchEngine.insight(p);
    return Scaffold(backgroundColor: AppColors.background, body: Stack(fit: StackFit.expand, children: [
      // Their photo, melted into the cream background.
      ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40), child: AppImage(p.photos.first)),
      DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0, .45, 1],
          colors: [AppColors.background.withValues(alpha: .55), AppColors.background.withValues(alpha: .8),
            AppColors.background]))),
      IgnorePointer(child: CustomPaint(painter: _RisingHearts(_loop))),
      ContentFrame(child: SafeArea(child: Padding(padding: const EdgeInsets.all(AppSpacing.xl), child: Column(children: [
        if (widget.superCrush case final by?) _stage(0, .4, _SuperCrushTag(
            by == SuperCrushBy.them ? l.superCrushMatchByThem(p.name) : l.superCrushMatchByYou)),
        const Spacer(),
        _Couple(intro: _intro, beat: _loop, them: p, superCrush: widget.superCrush != null),
        const SizedBox(height: AppSpacing.xl),
        _stage(.45, .75, ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => const LinearGradient(colors: [AppColors.primary, AppColors.ruby, AppColors.primary])
              .createShader(r),
          child: Text(l.itsAMatch, textAlign: TextAlign.center, style: AppText.displayLarge.copyWith(fontSize: 42)))),
        const SizedBox(height: AppSpacing.sm),
        _stage(.5, .8, Text(l.likeEachOther(p.name),
            style: AppText.bodyLarge.copyWith(color: AppColors.muted), textAlign: TextAlign.center)),
        const SizedBox(height: AppSpacing.md),
        _stage(.55, .85, Column(children: [
          CompatibilityPill(m.score),
          if (m.top case final reason?) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(l.reasonTitle(reason), style: AppText.labelLarge.copyWith(color: AppColors.primary),
                textAlign: TextAlign.center),
          ],
        ])),
        const Spacer(),
        _stage(.65, 1, Column(children: [
          AppButton(l.message, icon: Icons.chat_bubble_rounded, onPressed: () => Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (_) => ChatScreen(profile: p, newMatch: true)))),
          const SizedBox(height: AppSpacing.mdSm),
          AppButton(l.keepDiscovering, variant: AppButtonVariant.outline,
              onPressed: () => Navigator.pop(context, true)),
        ])),
      ])))),
    ]));
  }
}

/// "{name} SuperCrushed you" pill with a gold rim.
class _SuperCrushTag extends StatelessWidget {
  final String text;
  const _SuperCrushTag(this.text);
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const GradientBorderPainter(radius: AppRadius.pill, width: 1.5,
        colors: GoldPriceCard.defaultGradient, background: AppColors.glassStrong),
    child: Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.sm, 6, AppSpacing.md, 6),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const PerkArt(superCrushStarAsset, size: 20),
        const SizedBox(width: AppSpacing.xs),
        Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: AppText.labelMedium.copyWith(color: AppColors.primary))),
      ])));
}

/// The two photos tilted toward each other, joined by a beating medallion.
class _Couple extends StatelessWidget {
  final AnimationController intro, beat;
  final Profile them;
  final bool superCrush;
  const _Couple({required this.intro, required this.beat, required this.them, required this.superCrush});

  static const _w = 128.0, _h = 168.0;

  @override
  Widget build(BuildContext context) {
    final swing = CurvedAnimation(parent: intro, curve: const Interval(0, .5, curve: Curves.easeOutBack));
    final pop = CurvedAnimation(parent: intro, curve: const Interval(.3, .65, curve: Curves.elasticOut));
    final burst = CurvedAnimation(parent: intro, curve: const Interval(.32, .9));
    return SizedBox(height: _h + 40, child: AnimatedBuilder(animation: Listenable.merge([intro, beat]), builder: (_, __) {
      final s = swing.value, b = 1 + .06 * math.pow(math.sin(math.pi * 2 * ((beat.value * 8) % 1)), 8);
      Widget card(Widget photo, double side) => Transform.translate(
        offset: Offset(side * (_w * .38 + 120 * (1 - s)), 0),
        child: Transform.rotate(angle: side * (.14 - .3 * (1 - s)),
          child: Opacity(opacity: s.clamp(0.0, 1.0), child: _PhotoCard(photo: photo, width: _w, height: _h))));
      return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
        CustomPaint(size: const Size.square(260), painter: SparkleBurstPainter(burst.value, count: 16, reach: .52)),
        card(const _MyPhoto(), -1),
        card(AppImage(them.photos.first), 1),
        Positioned(bottom: 6, child: Transform.scale(scale: pop.value * b, child: _Medallion(superCrush: superCrush))),
      ]);
    }));
  }
}

class _PhotoCard extends StatelessWidget {
  final Widget photo; final double width, height;
  const _PhotoCard({required this.photo, required this.width, required this.height});
  @override
  Widget build(BuildContext context) => Container(width: width, height: height, padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.elevated),
    child: ClipRRect(borderRadius: BorderRadius.circular(AppRadius.card - 4), child: photo));
}

/// The signed-in user's main photo, or a placeholder until they add one.
class _MyPhoto extends StatelessWidget {
  const _MyPhoto();
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: currentUser.photos, builder: (_, __) =>
      switch (currentUser.photos.main) {
        final main? => PhotoImage(main),
        null => const ColoredBox(color: AppColors.secondary,
            child: Center(child: Icon(Icons.person_rounded, size: 48, color: AppColors.accent))),
      });
}

/// Ruby heart medallion; a SuperCrush match wears the star instead, in a gold rim.
class _Medallion extends StatelessWidget {
  final bool superCrush;
  const _Medallion({required this.superCrush});
  static const _size = 60.0;
  @override
  Widget build(BuildContext context) {
    final glow = [BoxShadow(color: AppColors.ruby.withValues(alpha: .35), blurRadius: 24, spreadRadius: 2)];
    if (superCrush) {
      return DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: glow),
          child: const SuperCrushBadge(size: _size));
    }
    return Container(width: _size, height: _size,
      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: glow,
          border: Border.all(color: AppColors.card, width: 3),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [AppColors.accent, AppColors.ruby])),
      child: const Icon(Icons.favorite_rounded, color: AppColors.onPrimary, size: 28));
  }
}

/// Soft hearts floating up the screen, each on its own lane, speed and sway.
class _RisingHearts extends CustomPainter {
  final Animation<double> t;
  _RisingHearts(this.t) : super(repaint: t);

  // (lane 0..1, phase, size, speed)
  static const _hearts = [(.08, .0, 14.0, 1), (.22, .55, 10.0, 2), (.35, .3, 18.0, 1), (.5, .8, 12.0, 2),
    (.64, .15, 16.0, 1), (.78, .65, 11.0, 2), (.9, .4, 15.0, 1), (.15, .9, 9.0, 3), (.7, .45, 9.0, 3)];

  @override
  void paint(Canvas canvas, Size size) {
    if (t.value == 0 && !t.isAnimating) return;
    for (final (lane, phase, s, speed) in _hearts) {
      final k = (t.value * speed + phase) % 1;
      final x = size.width * lane + 14 * math.sin(2 * math.pi * (k * 2 + phase));
      final y = size.height * (1.05 - 1.15 * k);
      // Fade in from the bottom and out near the top.
      final a = math.min(k / .15, (1 - k) / .3).clamp(0.0, 1.0) * .35;
      canvas.drawPath(_heart(Offset(x, y), s), Paint()..color = AppColors.accent.withValues(alpha: a));
    }
  }

  static Path _heart(Offset c, double s) => Path()
    ..moveTo(c.dx, c.dy + s * .35)
    ..cubicTo(c.dx - s * 1.1, c.dy - s * .35, c.dx - s * .45, c.dy - s * 1.0, c.dx, c.dy - s * .45)
    ..cubicTo(c.dx + s * .45, c.dy - s * 1.0, c.dx + s * 1.1, c.dy - s * .35, c.dx, c.dy + s * .35)
    ..close();

  @override
  bool shouldRepaint(_RisingHearts old) => false;
}
