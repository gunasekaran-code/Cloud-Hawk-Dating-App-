import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/tokens.dart';
import 'gold_border.dart';
import 'perk_art.dart';

/// Ripple rings and four-point sparkles flung out from the centre as [t] runs 0 → 1.
class SparkleBurstPainter extends CustomPainter {
  final double t;
  /// How many sparkles, and how far they fly as a fraction of the shortest side.
  final int count; final double reach;
  const SparkleBurstPainter(this.t, {this.count = 14, this.reach = .5});

  static const _colors = [AppColors.ruby, AppColors.accent, Color(0xFFEDDB8F), AppColors.primaryLight];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final c = size.center(Offset.zero), r = size.shortestSide * reach;
    // Two rings, the second a beat behind.
    for (final (delay, color) in const [(0.0, AppColors.ruby), (.15, AppColors.accent)]) {
      final k = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (k == 0 || k == 1) continue;
      canvas.drawCircle(c, r * (.35 + .75 * Curves.easeOutCubic.transform(k)), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * (1 - k) + .5
        ..color = color.withValues(alpha: .55 * (1 - k)));
    }
    final fly = Curves.easeOutCubic.transform(t), fade = 1 - Curves.easeIn.transform(t);
    for (var i = 0; i < count; i++) {
      // Alternate long and short throws so the burst doesn't read as a perfect ring.
      final a = 2 * math.pi * i / count + (i.isEven ? 0 : .2), d = r * (i.isEven ? 1 : .72) * (.3 + .7 * fly);
      final s = (i % 3 == 0 ? 9.0 : 6.0) * (1 - .4 * t);
      _sparkle(canvas, c + Offset(math.cos(a), math.sin(a)) * d, s,
          _colors[i % _colors.length].withValues(alpha: fade));
    }
  }

  static void _sparkle(Canvas canvas, Offset o, double s, Color color) {
    final path = Path()
      ..moveTo(o.dx, o.dy - s)..quadraticBezierTo(o.dx, o.dy, o.dx + s, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + s)..quadraticBezierTo(o.dx, o.dy, o.dx - s, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - s)..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(SparkleBurstPainter old) => old.t != t;
}

/// The SuperCrush star arriving: it springs in with a twist while rings and sparkles burst
/// around it, then keeps its gentle [LivePerkArt] shimmer. Driven by [progress] (0 → 1).
class SuperCrushBurst extends StatelessWidget {
  final Animation<double> progress; final double size;
  const SuperCrushBurst({super.key, required this.progress, this.size = 120});

  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: size * 2.2, child: AnimatedBuilder(
    animation: progress,
    builder: (_, child) {
      final t = progress.value;
      final pop = Curves.elasticOut.transform((t / .7).clamp(0.0, 1.0));
      return CustomPaint(painter: SparkleBurstPainter(((t - .08) / .8).clamp(0.0, 1.0)),
        child: Center(child: Opacity(opacity: (t / .15).clamp(0.0, 1.0),
            child: Transform.rotate(angle: -.6 * (1 - pop), child: Transform.scale(scale: pop, child: child)))));
    },
    child: LivePerkArt(superCrushStarAsset, size: size)));
}

/// Small round star badge with a gold rim, marking a SuperCrush on avatars and cards.
class SuperCrushBadge extends StatelessWidget {
  final double size;
  const SuperCrushBadge({super.key, this.size = 28});
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: GradientBorderPainter(radius: size, width: 1.5, colors: GoldPriceCard.defaultGradient,
        background: AppColors.card),
    child: SizedBox.square(dimension: size,
        child: Center(child: PerkArt(superCrushStarAsset, size: size * .62))));
}
