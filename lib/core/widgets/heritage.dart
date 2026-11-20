import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Signature details from the Redesign V1 Foundations board:
/// Qasr Amra arch, mashrabiya 8-point star, astrolabe ring and the
/// square-Kufic monogram.

/// Clips its child to an Umayyad arch: rounded top corners, small bottom
/// corners. Figma: top radius = 40% of width on the Home hero.
class ArchClip extends StatelessWidget {
  const ArchClip({
    super.key,
    required this.child,
    this.topRadiusFactor = 0.4,
    this.bottomRadius = 8,
    this.borderColor,
  });

  final Widget child;
  final double topRadiusFactor;
  final double bottomRadius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final top = (box.maxWidth.isFinite ? box.maxWidth : 300) *
            topRadiusFactor;
        final radius = BorderRadius.only(
          topLeft: Radius.circular(top),
          topRight: Radius.circular(top),
          bottomLeft: Radius.circular(bottomRadius),
          bottomRight: Radius.circular(bottomRadius),
        );
        return Container(
          foregroundDecoration: borderColor == null
              ? null
              : BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: borderColor!),
                ),
          child: ClipRRect(borderRadius: radius, child: child),
        );
      },
    );
  }
}

/// Outline of an 8-point star (two squares rotated 45°).
class MashrabiyaStar extends StatelessWidget {
  const MashrabiyaStar({
    super.key,
    required this.size,
    required this.color,
    this.opacity = 0.35,
    this.strokeWidth = 1,
  });

  final double size;
  final Color color;
  final double opacity;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _StarPainter(color.withValues(alpha: opacity), strokeWidth),
        ),
      );
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.color, this.strokeWidth);

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final inner = outer * 0.72;
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 8;
      final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  @override
  bool shouldRepaint(_StarPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

/// Dashed brass ring with a pointer dot: the astrolabe active state.
class AstrolabeRing extends StatelessWidget {
  const AstrolabeRing({
    super.key,
    required this.size,
    required this.color,
    this.fill,
    this.pointer = true,
    this.child,
  });

  final double size;
  final Color color;
  final Color? fill;
  final bool pointer;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(color, fill, pointer),
          child: Center(child: child),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.color, this.fill, this.pointer);

  final Color color;
  final Color? fill;
  final bool pointer;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1;
    if (fill != null) {
      canvas.drawCircle(c, r * 0.8, Paint()..color = fill!);
    }
    final tick = Paint()
      ..color = color
      ..strokeWidth = 1.25
      ..style = PaintingStyle.stroke;
    const dashes = 36;
    for (var i = 0; i < dashes; i++) {
      final a0 = i * 2 * math.pi / dashes;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        a0,
        (2 * math.pi / dashes) * 0.3,
        false,
        tick,
      );
    }
    if (pointer) {
      canvas.drawCircle(c + Offset(0, -r - 3), 2, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color || old.fill != fill || old.pointer != pointer;
}

/// Square-Kufic-inspired seal used on Splash and the cover. Drawn on a
/// 10×10 grid exactly as in the Figma frame.
class KuficMonogram extends StatelessWidget {
  const KuficMonogram({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _KuficPainter(color)),
      );
}

class _KuficPainter extends CustomPainter {
  _KuficPainter(this.color);

  final Color color;

  static const _bars = <List<double>>[
    [0, 0, 10, 1], [0, 0, 1, 10], [0, 9, 10, 1], [9, 0, 1, 7],
    [2, 2, 6, 1], [2, 2, 1, 5], [2, 6, 4, 1], [5, 4, 1, 3],
    [4, 4, 2, 1], [7, 4, 1, 5],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide / 10;
    final paint = Paint()..color = color;
    for (final b in _bars) {
      canvas.drawRect(Rect.fromLTWH(b[0] * u, b[1] * u, b[2] * u, b[3] * u),
          paint);
    }
  }

  @override
  bool shouldRepaint(_KuficPainter old) => old.color != color;
}
