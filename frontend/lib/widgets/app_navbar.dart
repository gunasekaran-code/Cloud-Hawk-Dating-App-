import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import '../services/haptics.dart';
import '../theme/tokens.dart';

/// One destination in [AppNavBar].
@immutable
class AppNavItem {
  final IconData icon, activeIcon;
  /// Spoken by screen readers and shown as a long-press tooltip.
  final String label;
  const AppNavItem({required this.icon, required this.activeIcon, required this.label});
}

/// Floating "liquid glass" tab bar, modelled on the iOS tab bar:
/// - tap a tab: the glass bubble glides there with a droplet overshoot;
/// - press and drag along the bar: the bubble lifts into a clear lens that follows
///   the finger, stretches like liquid, magnifies the icon beneath it, and on
///   release snaps to the nearest tab (a flick carries it further) and opens it.
/// Responsive across mobile, tablet, and web/desktop.
class AppNavBar extends StatefulWidget {
  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;
  const AppNavBar({super.key, required this.items, required this.currentIndex, required this.onSelected});

  static const height = 68.0;
  static const _inset = 6.0;

  @override
  State<AppNavBar> createState() => _AppNavBarState();
}

class _AppNavBarState extends State<AppNavBar> with TickerProviderStateMixin {
  // Gentle overshoot so the bubble settles like a droplet rather than stopping dead.
  static const _glide = Cubic(.3, 1.22, .45, 1);
  /// How quickly the bubble's trailing edge catches up with its leading edge (per second).
  static const _surfaceTension = 16.0;

  /// Glide between tabs after a tap or a released drag.
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 520), value: 1)..addListener(_wake);
  /// 0 = resting bubble, 1 = lifted lens while the finger is down.
  late final AnimationController _lift =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 220))..addListener(_wake);
  /// Drives the liquid trail; runs only while something is moving.
  late final Ticker _ticker = createTicker(_tick);
  final _frame = ValueNotifier(0);

  // Positions are in tab units: 0 = centre of the first tab, 1 = the second, …
  late double _from = widget.currentIndex.toDouble(), _to = _from, _tail = _from;
  double? _finger, _dragOrigin;
  int _hovered = -1;
  Duration _lastTick = Duration.zero;

  bool get _dragging => _finger != null;

  /// Leading edge of the bubble: under the finger while dragging, otherwise gliding.
  double get _head {
    final f = _finger;
    if (f != null) return lerpDouble(_dragOrigin, f, Curves.easeOutCubic.transform(_lift.value))!;
    return lerpDouble(_from, _to, _glide.transform(_c.value))!;
  }

  void _wake() {
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    final head = _head;
    _tail += (head - _tail) * (1 - math.exp(-dt * _surfaceTension));
    if (!_dragging && !_c.isAnimating && !_lift.isAnimating && (head - _tail).abs() < .002) {
      _tail = head;
      _ticker.stop();
    }
    _frame.value++;
  }

  @override
  void didUpdateWidget(AppNavBar old) {
    super.didUpdateWidget(old);
    // Already heading there (a released drag), or the finger is in control.
    if (old.currentIndex == widget.currentIndex || widget.currentIndex == _to || _dragging) return;
    _glideTo(widget.currentIndex);
  }

  void _glideTo(int index) {
    _from = _head;
    _to = index.toDouble();
    if (MediaQuery.of(context).disableAnimations) {
      _c.value = 1;
      _tail = _to;
      _frame.value++;
    } else {
      _c.forward(from: 0);
    }
  }

  // ---- Drag along the bar ----

  double _slotAt(double dx, double slot) => (dx / slot - .5).clamp(-.2, widget.items.length - .8);
  int _nearest(double p) => p.round().clamp(0, widget.items.length - 1);

  void _dragStart(DragStartDetails d, double slot) {
    _dragOrigin = _head;
    _finger = _slotAt(d.localPosition.dx, slot);
    _hovered = _nearest(_finger!);
    _c.stop();
    _lift.forward();
    _wake();
  }

  void _dragUpdate(DragUpdateDetails d, double slot) {
    _finger = _slotAt(d.localPosition.dx, slot);
    final k = _nearest(_finger!);
    if (k != _hovered) {
      _hovered = k;
      Haptics.selection();
    }
    _wake();
  }

  void _dragEnd(double velocity, double slot) {
    if (!_dragging) return;
    final head = _head;
    // A flick carries the lens on in the direction of travel, like iOS.
    final target = _nearest(head + velocity / slot * .12);
    _finger = _dragOrigin = null;
    _hovered = -1;
    _from = head;
    _to = target.toDouble();
    if (MediaQuery.of(context).disableAnimations) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
    _lift.reverse();
    if (target != widget.currentIndex) {
      widget.onSelected(target);
    } else {
      setState(() {}); // icons return to the current tab
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _c.dispose();
    _lift.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.items.length;
    const bubble = AppNavBar.height - AppNavBar._inset * 2;
    final screenWidth = MediaQuery.sizeOf(context).width;

    // Responsive UI Breakpoints
    final bool isMobile = screenWidth < 600;
    final bool isTablet = screenWidth >= 600 && screenWidth < 1024;

    // Dynamic Layout Constraints
    final double maxNavWidth = isMobile ? double.infinity : (isTablet ? 420.0 : 500.0);
    final double hPadding = isMobile ? 16.0 : 24.0;
    final double bPadding = isMobile ? 16.0 : (isTablet ? 24.0 : 32.0);

    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: bPadding),
      child: Padding(
        padding: EdgeInsets.fromLTRB(hPadding, 0, hPadding, 8.0),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxNavWidth),
            child: SizedBox(
              height: AppNavBar.height,
              // The glass is a background layer so the lifted lens can rise past its edge.
              child: Stack(clipBehavior: Clip.none, children: [
                const Positioned.fill(child: _LiquidGlassCapsule()),
                Padding(
                  padding: const EdgeInsets.all(AppNavBar._inset),
                  child: LayoutBuilder(builder: (context, box) {
                    final slot = box.maxWidth / n;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragStart: (d) => _dragStart(d, slot),
                      onHorizontalDragUpdate: (d) => _dragUpdate(d, slot),
                      onHorizontalDragEnd: (d) => _dragEnd(d.velocity.pixelsPerSecond.dx, slot),
                      onHorizontalDragCancel: () => _dragEnd(0, slot),
                      child: ValueListenableBuilder(valueListenable: _frame, builder: (context, _, __) {
                        final head = _head, tail = _tail;
                        final lift = Curves.easeOut.transform(_lift.value);
                        // Liquid: the bubble spans from its trailing to its leading edge.
                        final spread = (head - tail).abs() * slot;
                        final size = bubble * (1 + .2 * lift);
                        final w = math.min(size + spread, slot * 1.9);
                        final h = size - math.min(spread * .1, 6);
                        final centre = slot * ((head + tail) / 2 + .5);
                        final active = _dragging ? _nearest(head) : widget.currentIndex;
                        return Stack(clipBehavior: Clip.none, children: [
                          Positioned(left: centre - w / 2, top: (bubble - h) / 2, width: w, height: h,
                              child: _GlassBubble(lift: lift)),
                          Row(children: [
                            for (var k = 0; k < n; k++)
                              Expanded(child: _NavButton(
                                item: widget.items[k],
                                selected: k == active,
                                magnified: _dragging && k == active,
                                onTap: () => widget.onSelected(k),
                              )),
                          ]),
                        ]);
                      }),
                    );
                  }),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// The clear "liquid glass" capsule: no solid fill — just a saturated backdrop
/// blur with a faint white frost, top sheen, specular rim and a soft shadow,
/// so the screen behind stays visible through the bar.
class _LiquidGlassCapsule extends StatelessWidget {
  const _LiquidGlassCapsule();

  @override
  Widget build(BuildContext context) {
    const r = BorderRadius.all(Radius.circular(AppRadius.pill));
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: .10), blurRadius: 28, spreadRadius: -6, offset: const Offset(0, 12)),
        BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 6, offset: const Offset(0, 2)),
      ]),
      child: ClipRRect(borderRadius: r, child: BackdropFilter(
        // Blur, then boost saturation so whatever sits underneath glows through the glass.
        filter: ImageFilter.compose(outer: _saturate(1.6), inner: ImageFilter.blur(sigmaX: 22, sigmaY: 22)),
        child: Stack(children: [
          // Faint frost only — keeps the glass clear rather than coloured.
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Colors.white.withValues(alpha: .22), Colors.white.withValues(alpha: .08)])))),
          Positioned(left: 16, right: 16, top: 1.5, height: AppNavBar.height * .42,
            child: DecoratedBox(decoration: BoxDecoration(borderRadius: r, gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Colors.white.withValues(alpha: .35), Colors.white.withValues(alpha: 0)])))),
          const Positioned.fill(child: CustomPaint(painter: _RimPainter(width: 1.2, colors: [
            Color(0xE6FFFFFF), Color(0x59FFFFFF), Color(0x33FFFFFF), Color(0x99FFFFFF)],
            stops: [0, .35, .65, 1]))),
        ]),
      )),
    );
  }

  static ColorFilter _saturate(double s) {
    const r = .2126, g = .7152, b = .0722;
    final i = 1 - s;
    return ColorFilter.matrix([
      r * i + s, g * i, b * i, 0, 0,
      r * i, g * i + s, b * i, 0, 0,
      r * i, g * i, b * i + s, 0, 0,
      0, 0, 0, 1, 0,
    ]);
  }
}

/// Pink-red of the selected icon, sitting on the rose bubble.
final _selectedIcon = Color.lerp(AppColors.primary, AppColors.primary, .25)!;

/// The raised selection droplet: pastel rose glass, lighter at the crown, with a soft pink halo.
/// While dragged ([lift] → 1) it turns into a clearer, brighter lens.
class _GlassBubble extends StatelessWidget {
  final double lift;
  const _GlassBubble({required this.lift});

  static final _blush = Color.lerp(Colors.white, AppColors.secondary, .55)!;
  static final _rose = Color.lerp(AppColors.secondary, AppColors.primaryLight, .4)!;
  static final _petal = Color.lerp(AppColors.secondary, AppColors.primaryLight, .75)!;

  @override
  Widget build(BuildContext context) {
    const r = BorderRadius.all(Radius.circular(AppRadius.pill));
    final fill = 1 - .3 * lift;
    return IgnorePointer(child: DecoratedBox(
      decoration: BoxDecoration(borderRadius: r,
        gradient: RadialGradient(center: const Alignment(-.2, -.45), radius: .95,
            colors: [_blush.withValues(alpha: fill), _rose.withValues(alpha: fill), _petal.withValues(alpha: fill)],
            stops: const [0, .55, 1]),
        boxShadow: [
          BoxShadow(color: AppColors.primaryLight.withValues(alpha: .55 + .2 * lift), blurRadius: 16 + 10 * lift, spreadRadius: 1),
          BoxShadow(color: Colors.black.withValues(alpha: .22 - .1 * lift), blurRadius: 8 + 8 * lift,
              offset: Offset(0, 3 + 4 * lift)),
        ]),
      child: Stack(children: [
        FractionallySizedBox(heightFactor: .42, widthFactor: 1, alignment: Alignment.topCenter,
          child: Padding(padding: const EdgeInsets.fromLTRB(9, 3, 9, 0), child: DecoratedBox(
            decoration: BoxDecoration(borderRadius: r, gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Colors.white.withValues(alpha: .6 + .25 * lift), Colors.white.withValues(alpha: 0)]))))),
        Positioned.fill(child: CustomPaint(painter: _RimPainter(width: 1 + .8 * lift, colors: const [
          Color(0xCCFFFFFF), Color(0x40FFFFFF), Color(0x80DEA6B3)], stops: const [0, .5, 1]))),
      ]),
    ));
  }
}

class _NavButton extends StatefulWidget {
  final AppNavItem item;
  final bool selected;
  /// Under the lifted lens while dragging: drawn larger, as if seen through glass.
  final bool magnified;
  final VoidCallback onTap;
  const _NavButton({required this.item, required this.selected, required this.onTap, this.magnified = false});
  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> {
  bool _pressed = false;
  bool _hovered = false; // Added hover state for Web/Desktop interaction

  void _press(bool v) { if (_pressed != v) setState(() => _pressed = v); }
  void _hover(bool v) { if (_hovered != v) setState(() => _hovered = v); }

  @override
  Widget build(BuildContext context) {
    final s = widget.selected;
    
    // Scale responds to press, selection, and web hover
    final scale = widget.magnified ? 1.22 : (_pressed ? 0.86 : (s ? 1.06 : (_hovered ? 1.08 : 1.0)));

    return Semantics(selected: s, button: true, label: widget.item.label, excludeSemantics: true,
      child: Tooltip(message: widget.item.label, triggerMode: TooltipTriggerMode.longPress,
        // MouseRegion adds the pointing hand cursor and hover callbacks on Web/Desktop
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => _hover(true),
          onExit: (_) => _hover(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque, onTap: widget.onTap,
            onTapDown: (_) => _press(true), onTapUp: (_) => _press(false), onTapCancel: () => _press(false),
            child: AnimatedScale(
              scale: scale, 
              duration: AppDurations.fast, curve: Curves.easeOutBack,
              child: Center(child: TweenAnimationBuilder<Color?>(
                // Light icons on the clear glass; a soft shadow keeps them legible over pale screens.
                tween: ColorTween(end: s ? _selectedIcon : Colors.white.withValues(alpha: .95)),
                duration: AppDurations.base, curve: Curves.easeOut,
                builder: (context, c, _) => Icon(
                  s ? widget.item.activeIcon : widget.item.icon, size: 24, color: c,
                  shadows: s ? null : [Shadow(color: AppColors.primaryLight.withValues(alpha: .35), blurRadius: 6, offset: const Offset(0, 1))]
                ),
              )),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gradient hairline around a capsule — the edge light that sells the glass.
class _RimPainter extends CustomPainter {
  final double width;
  final List<Color> colors;
  final List<double> stops;
  const _RimPainter({required this.width, required this.colors, required this.stops});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(width / 2), Radius.circular(size.shortestSide / 2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: colors, stops: stops).createShader(rect));
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.width != width || old.colors != colors || old.stops != stops;
}