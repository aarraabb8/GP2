import 'dart:math' as math;

import 'package:flutter/material.dart';

part 'stamp_art.g.dart';

void _poly(Canvas c, List<Offset> pts, Paint p) {
  final path = Path()..addPolygon(pts, false);
  c.drawPath(path, p);
}

void _closed(Canvas c, List<Offset> pts, Paint p) {
  final path = Path()..addPolygon(pts, true);
  c.drawPath(path, p);
}

// Emitted by tool/brand/stamps.py for filled polygons ('f' ops); no
// current artwork uses one, so the analyzer sees it as unused.
// ignore: unused_element
void _filled(Canvas c, List<Offset> pts, Paint p) {
  final path = Path()..addPolygon(pts, true);
  c.drawPath(path, p);
}

void _quad(Canvas c, double x0, double y0, double cx, double cy, double x1, double y1, Paint p) {
  c.drawPath(Path()..moveTo(x0, y0)..quadraticBezierTo(cx, cy, x1, y1), p);
}

void _arc(Canvas c, double cx, double cy, double r, double a0, double a1, Paint p) {
  c.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: r), a0 * math.pi / 180,
      (a1 - a0) * math.pi / 180, false, p);
}

/// Line-art illustration of one destination (Figma "Stamp Art/*").
class StampArtPainter extends CustomPainter {
  const StampArtPainter(this.stampId, this.ink);

  final String stampId;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 100;
    canvas
      ..save()
      ..translate((size.width - 100 * s) / 2, (size.height - 100 * s) / 2)
      ..scale(s);
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = ink;
    _paintArt(canvas, stampId, stroke, fill);
    canvas.restore();
  }

  @override
  bool shouldRepaint(StampArtPainter old) => old.stampId != stampId || old.ink != ink;
}
