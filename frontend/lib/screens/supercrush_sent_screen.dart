import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../data/mock.dart';
import '../l10n/match_text.dart';
import '../services/haptics.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/content_frame.dart';
import '../widgets/gold_border.dart';
import '../widgets/perk_art.dart';
import '../widgets/profile_bits.dart';
import '../widgets/sparkle_burst.dart';

/// Shows the star burst and "SuperCrush Sent!" over Discover; completes once it's dismissed
/// (a tap anywhere, or on its own after a moment).
Future<void> showSuperCrushSent(BuildContext context, Profile profile, int remaining) =>
    Navigator.push(context, PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: AppDurations.base,
      reverseTransitionDuration: AppDurations.base,
      pageBuilder: (_, a, __) => FadeTransition(opacity: a,
          child: SuperCrushSentScreen(profile: profile, remaining: remaining))));

/// Their photo in a gold ring with a turning ruby halo; the SuperCrush star bursts in and
/// lands on it like a badge. Below, the gradient title, what happens next, and how many
/// SuperCrushes are left. A thin bar counts down to closing on its own.
class SuperCrushSentScreen extends StatefulWidget {
  final Profile profile;
  /// SuperCrushes left after this one.
  final int remaining;
  const SuperCrushSentScreen({super.key, required this.profile, required this.remaining});
  @override
  State<SuperCrushSentScreen> createState() => _SuperCrushSentScreenState();
}

class _SuperCrushSentScreenState extends State<SuperCrushSentScreen> with TickerProviderStateMixin {
  static const _stay = Duration(milliseconds: 3200);

  /// Entrance: photo, star burst, then the words.
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  /// Halo rotation and drifting sparkles.
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 9));
  /// Countdown to closing on its own.
  late final _life = AnimationController(vsync: this, duration: _stay)
    ..addStatusListener((s) { if (s == AnimationStatus.completed) _close(); });
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    Haptics.success();
    _life.forward();
  }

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
  void dispose() { _intro.dispose(); _loop.dispose(); _life.dispose(); super.dispose(); }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    Navigator.pop(context);
  }

  Animation<double> _at(double from, double to, [Curve curve = Curves.easeOutCubic]) =>
      CurvedAnimation(parent: _intro, curve: Interval(from, to, curve: curve));

  /// Fades and lifts [child] in over the [from]–[to] slice of the entrance.
  Widget _stage(double from, double to, Widget child) {
    final a = _at(from, to);
    return FadeTransition(opacity: a, child: SlideTransition(
        position: Tween(begin: const Offset(0, .3), end: Offset.zero).animate(a), child: child));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, p = widget.profile;
    final short = MediaQuery.sizeOf(context).height < 640;
    return Scaffold(backgroundColor: Colors.transparent, body: GestureDetector(
      behavior: HitTestBehavior.opaque, onTap: _close,
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28), child: Stack(fit: StackFit.expand, children: [
        // Cream glass tinted by their photo, with a ruby glow where the star lands.
        ColoredBox(color: AppColors.background.withValues(alpha: .82)),
        Opacity(opacity: .28, child: ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
            child: AppImage(p.photos.first))),
        const DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(
            center: Alignment(0, -.32), radius: .75,
            colors: [Color(0x33C8143A), Color(0x14DEA6B3), Color(0x00FFF8F6)], stops: [0, .45, 1]))),
        IgnorePointer(child: CustomPaint(painter: _DriftingSparkles(_loop))),

        ContentFrame(maxWidth: 480, child: SafeArea(child: Center(child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xl),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _Hero(photo: p.photos.first, intro: _intro, loop: _loop, avatar: short ? 112 : 140),
            SizedBox(height: short ? AppSpacing.lg : AppSpacing.xxl),
            _stage(.4, .7, ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (r) => const LinearGradient(
                  colors: [AppColors.primary, AppColors.ruby, AppColors.primary]).createShader(r),
              child: Text(l.superCrushSentTitle, textAlign: TextAlign.center,
                  style: AppText.displayLarge.copyWith(fontSize: short ? 34 : 40)))),
            const SizedBox(height: AppSpacing.sm),
            _stage(.5, .8, ConstrainedBox(constraints: const BoxConstraints(maxWidth: 340),
              child: Text(l.superCrushSentBody(p.name), textAlign: TextAlign.center,
                  style: AppText.bodyLarge.copyWith(color: AppColors.muted, height: 1.45)))),
            const SizedBox(height: AppSpacing.xl),
            _stage(.6, .9, _GoldPill(child: Row(mainAxisSize: MainAxisSize.min, children: [
              const PerkArt(superCrushStarAsset, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Text(l.superCrushesLeft(widget.remaining),
                  style: AppText.labelLarge.copyWith(color: AppColors.primary)),
            ]))),
            SizedBox(height: short ? AppSpacing.xl : AppSpacing.section),
            _stage(.7, 1, _Countdown(progress: _life)),
          ]))))),
      ])),
    ));
  }
}

/// Their photo in a gold ring, a turning ruby halo around it, and the SuperCrush star
/// bursting in at the lower right like a badge.
class _Hero extends StatelessWidget {
  final String photo;
  final AnimationController intro, loop;
  final double avatar;
  const _Hero({required this.photo, required this.intro, required this.loop, required this.avatar});

  @override
  Widget build(BuildContext context) {
    final box = avatar + 72;
    final ring = avatar + 8;
    final badge = avatar * .46;
    // Badge centre on the ring, 45° down-right.
    final badgeOffset = ring / 2 * .74;
    final appear = CurvedAnimation(parent: intro, curve: const Interval(0, .4, curve: Curves.easeOutCubic));
    final pop = CurvedAnimation(parent: intro, curve: const Interval(.12, .75, curve: Curves.elasticOut));

    return SizedBox.square(dimension: box, child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      // Turning halo.
      FadeTransition(opacity: CurvedAnimation(parent: intro, curve: const Interval(.2, .6)),
          child: RotationTransition(turns: loop,
              child: CustomPaint(size: Size.square(ring + 30), painter: const _HaloPainter()))),
      // Photo in a gold ring.
      FadeTransition(opacity: appear, child: ScaleTransition(
        scale: Tween(begin: .82, end: 1.0).animate(appear),
        child: Container(
          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
            BoxShadow(color: AppColors.ruby.withValues(alpha: .22), blurRadius: 36, spreadRadius: 2),
            BoxShadow(color: AppColors.primary.withValues(alpha: .18), blurRadius: 16, offset: const Offset(0, 8)),
          ]),
          child: CustomPaint(
            painter: GradientBorderPainter(radius: ring / 2, width: 3, colors: GoldPriceCard.defaultGradient,
                background: AppColors.card),
            child: Padding(padding: const EdgeInsets.all(4),
                child: ClipOval(child: AppImage(photo, width: avatar, height: avatar))))))),
      // Gold disc the star lands on.
      Transform.translate(offset: Offset(badgeOffset, badgeOffset), child: ScaleTransition(scale: pop,
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
            BoxShadow(color: AppColors.ruby.withValues(alpha: .35), blurRadius: 20, spreadRadius: 1)]),
          child: CustomPaint(
            painter: GradientBorderPainter(radius: badge / 2, width: 2, colors: GoldPriceCard.defaultGradient,
                background: AppColors.card),
            child: SizedBox.square(dimension: badge))))),
      // The star itself, with its burst of rings and sparkles.
      Transform.translate(offset: Offset(badgeOffset, badgeOffset),
          child: IgnorePointer(child: SuperCrushBurst(progress: intro, size: badge * .66))),
    ]));
  }
}

/// A gold-rimmed glass pill.
class _GoldPill extends StatelessWidget {
  final Widget child;
  const _GoldPill({required this.child});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.pill), boxShadow: [
      BoxShadow(color: AppColors.primary.withValues(alpha: .08), blurRadius: 18, offset: const Offset(0, 6))]),
    child: CustomPaint(
      painter: const GradientBorderPainter(radius: AppRadius.pill, width: 1.5,
          colors: GoldPriceCard.defaultGradient, background: AppColors.glassStrong),
      child: Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.mdSm, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
          child: child)));
}

/// Thin ruby bar that fills as the screen counts down to closing.
class _Countdown extends StatelessWidget {
  final Animation<double> progress;
  const _Countdown({required this.progress});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.pill),
    child: SizedBox(width: 72, height: 3, child: AnimatedBuilder(animation: progress, builder: (_, __) => Stack(children: [
      const Positioned.fill(child: ColoredBox(color: AppColors.border)),
      FractionallySizedBox(widthFactor: progress.value, heightFactor: 1, alignment: Alignment.centerLeft,
          child: const DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(colors: [AppColors.accent, AppColors.ruby])))),
    ]))));
}

/// A ruby-to-gold arc fading out along the ring; rotated by its parent.
class _HaloPainter extends CustomPainter {
  const _HaloPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final c = rect.center, r = size.width / 2 - 2;
    canvas.drawCircle(c, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.accent.withValues(alpha: .25));
    canvas.drawCircle(c, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(colors: [
        AppColors.ruby.withValues(alpha: 0), AppColors.ruby.withValues(alpha: .7),
        GoldPriceCard.defaultGradient.first, AppColors.ruby.withValues(alpha: 0),
      ], stops: const [0, .45, .62, .8]).createShader(rect));
    // A bright bead riding the head of the arc.
    const head = 2 * math.pi * .62;
    canvas.drawCircle(c + Offset(math.cos(head), math.sin(head)) * r, 3.2,
        Paint()..color = GoldPriceCard.defaultGradient.first);
  }

  @override
  bool shouldRepaint(_HaloPainter old) => false;
}

/// Small four-point sparkles in ruby and gold, drifting up and twinkling.
class _DriftingSparkles extends CustomPainter {
  final Animation<double> t;
  _DriftingSparkles(this.t) : super(repaint: t);

  // (lane 0..1, phase, size, speed, gold?)
  static const _sparkles = [(.1, .0, 7.0, 1, true), (.24, .5, 5.0, 2, false), (.38, .25, 9.0, 1, false),
    (.55, .75, 6.0, 2, true), (.68, .1, 8.0, 1, false), (.82, .6, 5.0, 2, true), (.92, .35, 7.0, 1, false),
    (.16, .85, 4.0, 3, true), (.74, .45, 4.0, 3, true), (.46, .95, 5.0, 2, false)];

  @override
  void paint(Canvas canvas, Size size) {
    if (t.value == 0 && !t.isAnimating) return;
    for (final (lane, phase, s, speed, gold) in _sparkles) {
      final k = (t.value * speed + phase) % 1;
      final x = size.width * lane + 10 * math.sin(2 * math.pi * (k * 2 + phase));
      final y = size.height * (1.05 - 1.15 * k);
      final twinkle = .55 + .45 * math.sin(2 * math.pi * (k * 6 + phase));
      final a = math.min(k / .15, (1 - k) / .3).clamp(0.0, 1.0) * .55 * twinkle;
      final color = gold ? GoldPriceCard.defaultGradient.last : AppColors.ruby;
      canvas.drawPath(_sparkle(Offset(x, y), s), Paint()..color = color.withValues(alpha: a));
    }
  }

  static Path _sparkle(Offset c, double s) {
    final w = s * .28;
    return Path()
      ..moveTo(c.dx, c.dy - s)
      ..quadraticBezierTo(c.dx + w, c.dy - w, c.dx + s, c.dy)
      ..quadraticBezierTo(c.dx + w, c.dy + w, c.dx, c.dy + s)
      ..quadraticBezierTo(c.dx - w, c.dy + w, c.dx - s, c.dy)
      ..quadraticBezierTo(c.dx - w, c.dy - w, c.dx, c.dy - s)
      ..close();
  }

  @override
  bool shouldRepaint(_DriftingSparkles old) => false;
}
