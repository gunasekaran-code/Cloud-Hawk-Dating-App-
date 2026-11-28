import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/app_status_service.dart';
import '../services/connection_monitor.dart';
import '../theme/tokens.dart';

/// 3D-style illustrations for the connection screens, drawn in the app's ruby / blush /
/// cream palette: extruded, glossy shapes floating over a soft shadow.
/// - [ConnectionProblem.offline]: a ruby Wi-Fi symbol crossed out by a clay bar.
/// - [ConnectionProblem.server]: a sleepy blush cloud with a ruby "!" bubble.
class ConnectionArt extends StatefulWidget {
  final ConnectionProblem problem;
  final double size;
  const ConnectionArt({super.key, required this.problem, this.size = 220});
  @override
  State<ConnectionArt> createState() => _ConnectionArtState();
}

class _ConnectionArtState extends State<ConnectionArt> with SingleTickerProviderStateMixin {
  late final _float = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _float.value = .25;
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() { _float.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: AnimatedBuilder(
    animation: _float,
    builder: (_, __) => CustomPaint(
      size: Size.square(widget.size),
      painter: widget.problem == ConnectionProblem.offline
          ? _NoInternetPainter(_float.value) : _ServerPainter(_float.value))));
}

// ── Palette ──────────────────────────────────────────────────────────────────
const _rubyLight = Color(0xFFF2617F);
final _rubyDark = Color.lerp(AppColors.ruby, AppColors.primary, .55)!;
const _rubySide = Color(0xFF6E0E22);
const _clayDeep = Color(0xFFDDBEC5);

// ── Shared 3D helpers ────────────────────────────────────────────────────────

/// Soft contact shadow; shrinks as the art floats up.
void _groundShadow(Canvas c, Offset centre, double width, double height) {
  c.drawOval(Rect.fromCenter(center: centre, width: width, height: height), Paint()
    ..color = AppColors.primary.withValues(alpha: .2)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, height * .45));
}

/// Draws [draw] repeatedly, stepping down-right, to fake an extruded side.
void _extrude(Canvas c, double depth, void Function(Offset shift) draw) {
  for (var d = depth; d > 0; d -= .75) {
    draw(Offset(d * .35, d));
  }
}

/// Glossy sphere: extruded side, lit from the top-left, with a soft specular highlight.
void _sphere(Canvas c, Offset centre, double r, {required List<Color> colors, required Color side, double depth = 0}) {
  if (depth > 0) _extrude(c, depth, (o) => c.drawCircle(centre + o, r, Paint()..color = side));
  final rect = Rect.fromCircle(center: centre, radius: r);
  c.drawCircle(centre, r, Paint()..shader = RadialGradient(center: const Alignment(-.35, -.45), radius: 1.05,
      colors: colors, stops: const [0, .55, 1]).createShader(rect));
  c.drawOval(Rect.fromCenter(center: centre + Offset(-r * .3, -r * .42), width: r * .78, height: r * .44),
      Paint()
        ..color = Colors.white.withValues(alpha: .7)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .09));
}

/// Little glossy beads drifting around the art.
void _beads(Canvas c, double s, double t, List<(double, double, double, bool)> beads) {
  for (final (x, y, r, ruby) in beads) {
    final dy = math.sin(2 * math.pi * (t + x)) * s * .025;
    _sphere(c, Offset(x * s, y * s + dy), r * s,
        colors: ruby ? const [_rubyLight, AppColors.ruby, _rubySide] : const [Colors.white, AppColors.secondary, _clayDeep],
        side: ruby ? _rubySide : _clayDeep);
  }
}

// ── No internet ──────────────────────────────────────────────────────────────

class _NoInternetPainter extends CustomPainter {
  final double t;
  const _NoInternetPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width, f = math.sin(2 * math.pi * t);
    _groundShadow(canvas, Offset(s * .5, s * .92), s * .56 * (1 - .08 * f), s * .07);

    canvas.save();
    canvas.translate(0, -s * .035 * f - s * .02);

    final o = Offset(s * .5, s * .74), sw = s * .085, depth = s * .035;
    final arcs = Path();
    for (final r in const [.17, .31, .45]) {
      arcs.addArc(Rect.fromCircle(center: o, radius: r * s), -.75 * math.pi, .5 * math.pi);
    }
    final bounds = Rect.fromCircle(center: o, radius: .45 * s);
    Paint stroke() => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round;

    final a = Offset(s * .22, s * .2), b = Offset(s * .8, s * .8);

    // The Wi-Fi symbol on its own layer so the slash can cut a clean gap through it.
    canvas.saveLayer(Offset.zero & size, Paint());
    _extrude(canvas, depth, (off) => canvas.drawPath(arcs.shift(off), stroke()..color = _rubySide));
    canvas.drawPath(arcs, stroke()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [_rubyLight, AppColors.ruby, _rubyDark]).createShader(bounds));
    final gloss = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw * .2
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: .55);
    for (final r in const [.17, .31, .45]) {
      canvas.drawArc(Rect.fromCircle(center: o, radius: r * s + sw * .2), -.75 * math.pi + .14, .26 * math.pi,
          false, gloss);
    }
    _sphere(canvas, o, s * .072, colors: const [_rubyLight, AppColors.ruby, _rubySide], side: _rubySide,
        depth: depth);
    canvas.drawLine(a, b, Paint()
      ..strokeWidth = sw * 2.1
      ..strokeCap = StrokeCap.round
      ..blendMode = BlendMode.clear);
    canvas.restore();

    // Clay slash.
    _extrude(canvas, depth, (off) => canvas.drawLine(a + off, b + off, Paint()
      ..strokeWidth = sw * 1.05
      ..strokeCap = StrokeCap.round
      ..color = _clayDeep));
    canvas.drawLine(a, b, Paint()
      ..strokeWidth = sw * 1.05
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(colors: [Colors.white, AppColors.secondary]).createShader(Rect.fromPoints(a, b)));
    canvas.drawLine(a + Offset(-sw * .12, -sw * .2), Offset.lerp(a, b, .55)! + Offset(-sw * .12, -sw * .2), Paint()
      ..strokeWidth = sw * .18
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: .9));
    canvas.restore();

    _beads(canvas, s, t, const [(.12, .52, .03, true), (.86, .36, .022, false), (.9, .62, .016, true)]);
  }

  @override
  bool shouldRepaint(_NoInternetPainter old) => old.t != t;
}

// ── Server error ─────────────────────────────────────────────────────────────

class _ServerPainter extends CustomPainter {
  final double t;
  const _ServerPainter(this.t);

  static Path _cloud(double s) {
    Path oval(double x, double y, double r) => Path()..addOval(Rect.fromCircle(center: Offset(x * s, y * s), radius: r * s));
    var p = oval(.5, .47, .2);
    p = Path.combine(PathOperation.union, p, oval(.32, .57, .14));
    p = Path.combine(PathOperation.union, p, oval(.69, .55, .16));
    return Path.combine(PathOperation.union, p, Path()..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTRB(.18 * s, .55 * s, .84 * s, .72 * s), Radius.circular(.085 * s))));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width, f = math.sin(2 * math.pi * t), depth = s * .04;
    _groundShadow(canvas, Offset(s * .5, s * .9), s * .6 * (1 - .08 * f), s * .07);

    canvas.save();
    canvas.translate(0, -s * .035 * f);

    // Blush clay cloud.
    final cloud = _cloud(s);
    _extrude(canvas, depth, (o) => canvas.drawPath(cloud.shift(o), Paint()..color = _clayDeep));
    canvas.drawPath(cloud, Paint()..shader = const RadialGradient(center: Alignment(-.3, -.6), radius: .95,
        colors: [Colors.white, Color(0xFFFCF3F4), AppColors.secondary, Color(0xFFEBD2D7)],
        stops: [0, .35, .75, 1]).createShader(cloud.getBounds()));
    // Rim light along the top-left edge.
    canvas.save();
    canvas.clipPath(cloud);
    canvas.drawPath(cloud.shift(Offset(-s * .012, -s * .016)), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * .022
      ..color = Colors.white.withValues(alpha: .85)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .008));
    canvas.restore();

    // Sleepy face: closed eyes, rosy cheeks, a small "o".
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * .017
      ..strokeCap = StrokeCap.round
      ..color = AppColors.primary;
    for (final x in const [.42, .58]) {
      canvas.drawArc(Rect.fromCenter(center: Offset(x * s, .585 * s), width: .07 * s, height: .045 * s),
          .1 * math.pi, .8 * math.pi, false, ink);
    }
    for (final x in const [.35, .65]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x * s, .635 * s), width: .07 * s, height: .035 * s), Paint()
        ..color = AppColors.ruby.withValues(alpha: .18)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .01));
    }
    canvas.drawOval(Rect.fromCenter(center: Offset(.5 * s, .65 * s), width: .036 * s, height: .028 * s),
        Paint()..color = AppColors.primary.withValues(alpha: .85));

    // Ruby "!" bubble.
    final c = Offset(.74 * s, .29 * s), r = .088 * s;
    _sphere(canvas, c, r, colors: const [_rubyLight, AppColors.ruby, _rubySide], side: _rubySide, depth: depth * .7);
    final white = Paint()..color = Colors.white;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, -r * .14),
        width: r * .22, height: r * .78), Radius.circular(r * .11)), white);
    canvas.drawCircle(c + Offset(0, r * .5), r * .12, white);
    canvas.restore();

    _beads(canvas, s, t, const [(.12, .38, .028, false), (.2, .22, .018, true), (.9, .66, .022, false)]);
  }

  @override
  bool shouldRepaint(_ServerPainter old) => old.t != t;
}

// ── Maintenance & update ─────────────────────────────────────────────────────

/// 3D art for the maintenance (turning ruby gears) and update (clay phone with a ruby
/// arrow and a filling progress bar) screens, in the same style as [ConnectionArt].
class AppStatusArt extends StatefulWidget {
  final AppBlock block;
  final double size;
  const AppStatusArt({super.key, required this.block, this.size = 220});
  @override
  State<AppStatusArt> createState() => _AppStatusArtState();
}

class _AppStatusArtState extends State<AppStatusArt> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(milliseconds: 4800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _t.value = .3;
    } else if (!_t.isAnimating) {
      _t.repeat();
    }
  }

  @override
  void dispose() { _t.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: AnimatedBuilder(
    animation: _t,
    builder: (_, __) => CustomPaint(
      size: Size.square(widget.size),
      painter: widget.block == AppBlock.maintenance ? _MaintenancePainter(_t.value) : _UpdatePainter(_t.value))));
}

class _MaintenancePainter extends CustomPainter {
  final double t;
  const _MaintenancePainter(this.t);

  /// Gear outline with [teeth] teeth, rotated by [angle], with a round hole in the middle.
  static Path _gear(Offset c, double r, int teeth, double angle) {
    final p = Path()..fillType = PathFillType.evenOdd;
    final step = 2 * math.pi / teeth, inner = r * .8;
    for (var i = 0; i < teeth; i++) {
      final a = angle + i * step;
      final pts = [
        (a - step * .5, inner), (a - step * .2, inner), (a - step * .14, r), (a + step * .14, r),
        (a + step * .2, inner), (a + step * .5, inner),
      ];
      for (final (ang, rad) in pts) {
        final o = c + Offset(math.cos(ang), math.sin(ang)) * rad;
        i == 0 && ang == pts.first.$1 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
    }
    p.close();
    p.addOval(Rect.fromCircle(center: c, radius: r * .34));
    return p;
  }

  void _drawGear(Canvas canvas, Offset c, double r, int teeth, double angle, double depth,
      {required List<Color> face, required Color side}) {
    final g = _gear(c, r, teeth, angle);
    _extrude(canvas, depth, (o) => canvas.drawPath(g.shift(o), Paint()..color = side));
    canvas.drawPath(g, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: face).createShader(Rect.fromCircle(center: c, radius: r)));
    // Gloss along the upper-left rim.
    canvas.drawArc(Rect.fromCircle(center: c, radius: r * .66), math.pi * 1.05, math.pi * .45, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .1
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: .45));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width, f = math.sin(2 * math.pi * t), spin = 2 * math.pi * t / 3;
    _groundShadow(canvas, Offset(s * .5, s * .92), s * .6 * (1 - .06 * f), s * .07);
    canvas.save();
    canvas.translate(0, -s * .025 * f);
    // Small clay gear behind, turning the other way; then the big ruby gear.
    _drawGear(canvas, Offset(s * .72, s * .3), s * .13, 8, -spin * 1.6, s * .03,
        face: const [Colors.white, AppColors.secondary, _clayDeep], side: _clayDeep);
    _drawGear(canvas, Offset(s * .43, s * .56), s * .26, 10, spin, s * .045,
        face: [_rubyLight, AppColors.ruby, _rubyDark], side: _rubySide);
    // Clay hub caps.
    _sphere(canvas, Offset(s * .43, s * .56), s * .055,
        colors: const [Colors.white, AppColors.secondary, _clayDeep], side: _clayDeep, depth: s * .015);
    _sphere(canvas, Offset(s * .72, s * .3), s * .03,
        colors: const [_rubyLight, AppColors.ruby, _rubySide], side: _rubySide, depth: s * .01);
    canvas.restore();
    _beads(canvas, s, t, const [(.12, .3, .024, false), (.88, .62, .026, true), (.8, .82, .016, false)]);
  }

  @override
  bool shouldRepaint(_MaintenancePainter old) => old.t != t;
}

class _UpdatePainter extends CustomPainter {
  final double t;
  const _UpdatePainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width, f = math.sin(2 * math.pi * t), depth = s * .04;
    _groundShadow(canvas, Offset(s * .5, s * .93), s * .5 * (1 - .06 * f), s * .065);
    canvas.save();
    canvas.translate(0, -s * .03 * f);

    // Clay phone.
    final body = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * .5, s * .5), width: s * .44, height: s * .7),
        Radius.circular(s * .075));
    _extrude(canvas, depth, (o) => canvas.drawRRect(body.shift(o), Paint()..color = _clayDeep));
    canvas.drawRRect(body, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Colors.white, AppColors.secondary, Color(0xFFEBD2D7)]).createShader(body.outerRect));
    final screen = body.deflate(s * .03);
    canvas.drawRRect(screen, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF4F6), Color(0xFFF7DDE3)]).createShader(screen.outerRect));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s * .5, screen.top + s * .035),
        width: s * .1, height: s * .022), Radius.circular(s * .011)), Paint()..color = _clayDeep);

    // Ruby arrow bubble, nudging upward.
    final c = Offset(s * .5, s * .45 - s * .012 * math.sin(4 * math.pi * t)), r = s * .11;
    _sphere(canvas, c, r, colors: const [_rubyLight, AppColors.ruby, _rubySide], side: _rubySide, depth: s * .02);
    final arrow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    canvas.drawLine(c + Offset(0, r * .45), c + Offset(0, -r * .4), arrow);
    canvas.drawPath(Path()
      ..moveTo(c.dx - r * .38, c.dy - r * .02)
      ..lineTo(c.dx, c.dy - r * .42)
      ..lineTo(c.dx + r * .38, c.dy - r * .02), arrow);

    // Progress bar filling in a loop.
    final track = RRect.fromRectAndRadius(Rect.fromLTWH(s * .37, s * .67, s * .26, s * .028), Radius.circular(s * .014));
    canvas.drawRRect(track, Paint()..color = _clayDeep.withValues(alpha: .7));
    final fill = Curves.easeInOut.transform((t * 1.25).clamp(0.0, 1.0));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(track.left, track.top, track.width * fill, track.height),
        Radius.circular(s * .014)), Paint()..shader = const LinearGradient(colors: [AppColors.accent, AppColors.ruby])
        .createShader(track.outerRect));
    canvas.restore();
    _beads(canvas, s, t, const [(.16, .3, .026, true), (.84, .24, .02, false), (.86, .7, .024, true), (.14, .74, .016, false)]);
  }

  @override
  bool shouldRepaint(_UpdatePainter old) => old.t != t;
}
