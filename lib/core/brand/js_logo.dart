import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/js_colors.dart';
import '../theme/js_typography.dart';

part 'js_logo_geometry.g.dart';

/// Colour treatments of the JordanSide symbol (Figma "Logo/Symbol").
enum JsLogoColorway {
  /// Olive ring and star, brass pointers and route — on Limestone.
  light,

  /// Limestone ring and star, brass landscape — on Basalt or Olive.
  dark,

  /// Single colour Basalt, for print and embossing.
  monoBlack,

  /// Single colour Limestone, for photos and dark grounds.
  monoWhite,

  /// All brass — accent version, dark grounds only.
  brass,
}

/// Paints for one colourway.
@immutable
class _LogoInk {
  const _LogoInk(this.ring, this.star, this.pointer, this.road, this.leaf, this.centre);
  final Color ring, star, pointer, road, leaf, centre;

  static _LogoInk of(JsLogoColorway w) => switch (w) {
        JsLogoColorway.light => const _LogoInk(JsColors.olive, JsColors.olive,
            JsColors.brass, JsColors.brass, JsColors.olive, JsColors.brass),
        JsLogoColorway.dark => const _LogoInk(JsColors.limestone, JsColors.limestone,
            JsColors.brass, JsColors.limestone, JsColors.brass, JsColors.brass),
        JsLogoColorway.monoBlack => const _LogoInk(JsColors.basalt, JsColors.basalt,
            JsColors.basalt, JsColors.basalt, JsColors.basalt, JsColors.basalt),
        JsLogoColorway.monoWhite => const _LogoInk(JsColors.limestone, JsColors.limestone,
            JsColors.limestone, JsColors.limestone, JsColors.limestone, JsColors.limestone),
        JsLogoColorway.brass => const _LogoInk(JsColors.brass, JsColors.brass,
            JsColors.brass, JsColors.brass, JsColors.brass, JsColors.brass),
      };
}

/// Progress of each layer of the intro animation, 0 → 1.
@immutable
class LogoReveal {
  const LogoReveal({
    this.ring = 1,
    this.pointers = 1,
    this.star = 1,
    this.road = 1,
    this.leaf = 1,
  });

  /// Fully drawn symbol.
  static const complete = LogoReveal();

  final double ring, pointers, star, road, leaf;

  /// Layer timings from the Figma storyboard (1.0 s total).
  factory LogoReveal.at(double t) {
    double seg(double a, double b) =>
        Curves.easeOutCubic.transform(((t - a) / (b - a)).clamp(0.0, 1.0));
    return LogoReveal(
      ring: seg(0.0, 0.30),
      pointers: seg(0.20, 0.40),
      star: seg(0.25, 0.60),
      road: seg(0.45, 0.75),
      leaf: seg(0.55, 0.80),
    );
  }

  bool get isComplete =>
      ring == 1 && pointers == 1 && star == 1 && road == 1 && leaf == 1;
}

/// Draws the symbol on a 100×100 grid scaled to the canvas.
class JsLogoPainter extends CustomPainter {
  const JsLogoPainter({
    this.colorway = JsLogoColorway.light,
    this.reveal = LogoReveal.complete,
    this.simplified = false,
  });

  final JsLogoColorway colorway;
  final LogoReveal reveal;

  /// Small-size version: one pointer, solid star, heavier ring (< 32 px).
  final bool simplified;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = _LogoInk.of(colorway);
    final s = math.min(size.width, size.height) / 100;
    canvas
      ..save()
      ..translate((size.width - 100 * s) / 2, (size.height - 100 * s) / 2)
      ..scale(s);

    // 1 · ring arcs draw in
    if (reveal.ring > 0) {
      final ring = Paint()
        ..color = ink.ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = _ringW + (simplified ? 1.6 : 0);
      final rect = Rect.fromCircle(center: const Offset(50, 50), radius: _ringR);
      for (final (a, b) in _ringArcs) {
        final sweep = (b - a) * reveal.ring;
        canvas.drawArc(rect, a * math.pi / 180, sweep * math.pi / 180, false, ring);
      }
    }

    // 2 · pointers
    if (reveal.pointers > 0) {
      final p = Paint()..color = ink.pointer.withValues(alpha: reveal.pointers);
      for (var i = 0; i < (simplified ? 1 : 3); i++) {
        canvas.drawPath(_pointer(i), p);
      }
    }

    // 3 · eight-point star rotates in (−22.5° → 0°)
    if (reveal.star > 0) {
      canvas.save();
      canvas.translate(50, 46);
      canvas.rotate((1 - reveal.star) * -math.pi / 8);
      canvas.translate(-50, -46);
      final a = reveal.star;
      if (simplified) {
        canvas.drawPath(_starPath(small: true), Paint()..color = ink.star.withValues(alpha: a));
      } else {
        canvas.drawPath(
          _starPath(),
          Paint()
            ..color = ink.star.withValues(alpha: a)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.6
            ..strokeJoin = StrokeJoin.miter,
        );
        canvas.drawPath(_centrePath(), Paint()..color = ink.centre.withValues(alpha: a));
      }
      canvas.restore();
    }

    // 4 · route sweeps up from the lower left
    if (reveal.road > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(30, 100 - 36 * reveal.road, 30 + 28 * reveal.road, 90));
      canvas.drawPath(_roadPath(), Paint()..color = ink.road);
      canvas.restore();
    }

    // 5 · landscape resolves
    if (reveal.leaf > 0) {
      canvas.drawPath(_leafPath(), Paint()..color = ink.leaf.withValues(alpha: reveal.leaf));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(JsLogoPainter old) =>
      old.colorway != colorway || old.reveal != reveal || old.simplified != simplified;
}

/// The JordanSide symbol. Switches to the simplified drawing below 32 px.
class JsLogoMark extends StatelessWidget {
  const JsLogoMark({
    super.key,
    this.size = 48,
    this.colorway = JsLogoColorway.light,
    this.semanticLabel = 'JordanSide',
  });

  final double size;
  final JsLogoColorway colorway;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final mark = CustomPaint(
      size: Size.square(size),
      painter: JsLogoPainter(colorway: colorway, simplified: size < 32),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: mark);
    return Semantics(image: true, label: semanticLabel, child: mark);
  }
}

/// Picks the symbol colourway that suits the current theme.
JsLogoColorway logoColorwayFor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? JsLogoColorway.dark
        : JsLogoColorway.light;

/// Symbol + "JordanSide" wordmark (Cormorant Garamond SemiBold).
///
/// The wordmark stays Latin in Arabic layouts — it is the brand name.
class JsLogo extends StatelessWidget {
  const JsLogo({
    super.key,
    this.stacked = false,
    this.height = 40,
    this.colorway,
  });

  final bool stacked;

  /// Height of the symbol.
  final double height;
  final JsLogoColorway? colorway;

  @override
  Widget build(BuildContext context) {
    final cw = colorway ?? logoColorwayFor(context);
    final wordColor = switch (cw) {
      JsLogoColorway.light || JsLogoColorway.monoBlack => JsColors.basalt,
      JsLogoColorway.brass => JsColors.brass,
      _ => JsColors.limestone,
    };
    final word = Text(
      'JordanSide',
      textDirection: TextDirection.ltr,
      style: TextStyle(
        fontFamily: JsFonts.displayLatin,
        fontWeight: FontWeight.w600,
        fontSize: stacked ? height * 0.5 : height * 0.75,
        height: 1,
        color: wordColor,
      ),
    );
    final mark = JsLogoMark(size: height, colorway: cw, semanticLabel: null);
    return Semantics(
      label: 'JordanSide',
      image: true,
      child: ExcludeSemantics(
        child: stacked
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                mark,
                SizedBox(height: height * 0.08),
                word,
              ])
            : Row(
                mainAxisSize: MainAxisSize.min,
                textDirection: TextDirection.ltr,
                children: [mark, SizedBox(width: height * 0.2), word],
              ),
      ),
    );
  }
}

/// Animated logo intro: ring draws, pointers settle, star rotates in, route
/// and landscape resolve, then the wordmark rises (1.0 s, from the Figma
/// storyboard). Tap to skip. With reduced motion it shows the final frame
/// with a 150 ms fade.
class JsAnimatedLogo extends StatefulWidget {
  const JsAnimatedLogo({
    super.key,
    this.size = 120,
    this.colorway = JsLogoColorway.dark,
    this.showWordmark = true,
    this.duration = const Duration(milliseconds: 1000),
    this.onCompleted,
  });

  final double size;
  final JsLogoColorway colorway;
  final bool showWordmark;
  final Duration duration;

  /// Called once, when the animation reaches its final frame (or is skipped).
  final VoidCallback? onCompleted;

  @override
  State<JsAnimatedLogo> createState() => _JsAnimatedLogoState();
}

class _JsAnimatedLogoState extends State<JsAnimatedLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration);
  bool _notified = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _c.duration = const Duration(milliseconds: 150);
    }
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _notify();
    });
    _c.forward();
  }

  void _notify() {
    if (_notified) return;
    _notified = true;
    widget.onCompleted?.call();
  }

  void _skip() {
    if (_c.isAnimating) _c.value = 1;
    _notify();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final wordColor = widget.colorway == JsLogoColorway.light ||
            widget.colorway == JsLogoColorway.monoBlack
        ? JsColors.basalt
        : JsColors.limestone;
    return Semantics(
      label: 'JordanSide',
      image: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final reveal = reduce ? LogoReveal.complete : LogoReveal.at(t);
            final opacity = reduce ? t : 1.0;
            final w = reduce
                ? 1.0
                : Curves.easeOutCubic.transform(((t - 0.7) / 0.3).clamp(0.0, 1.0));
            return Opacity(
              opacity: opacity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomPaint(
                    size: Size.square(widget.size),
                    painter: JsLogoPainter(colorway: widget.colorway, reveal: reveal),
                  ),
                  if (widget.showWordmark) ...[
                    SizedBox(height: widget.size * 0.12),
                    Opacity(
                      opacity: w,
                      child: Transform.translate(
                        offset: Offset(0, 6 * (1 - w)),
                        child: Text(
                          'JordanSide',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontFamily: JsFonts.displayLatin,
                            fontWeight: FontWeight.w600,
                            fontSize: widget.size * 0.36,
                            height: 1,
                            color: wordColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
