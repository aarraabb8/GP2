// GENERATED from tool/brand/logo.py (100x100 grid). Do not edit by hand.
part of 'js_logo.dart';

/// Ring arcs as (startDeg, endDeg), screen angles (0 = east, clockwise).
const List<(double, double)> _ringArcs = [(283, 347), (193, 257), (112, 167)];
const double _ringR = 33;
const double _ringW = 4.6;

Path _pointer(int i) {
  switch (i) {
    case 0:
      final p = Path()
        ..moveTo(50, 2.5)
        ..lineTo(53.4, 11.5)
        ..lineTo(50, 16.5)
        ..lineTo(46.6, 11.5)
        ..close();
      return p;
    case 1:
      final p = Path()
        ..moveTo(2.5, 50)
        ..lineTo(11.5, 46.6)
        ..lineTo(16.5, 50)
        ..lineTo(11.5, 53.4)
        ..close();
      return p;
    case 2:
      final p = Path()
        ..moveTo(97.5, 50)
        ..lineTo(88.5, 53.4)
        ..lineTo(83.5, 50)
        ..lineTo(88.5, 46.6)
        ..close();
      return p;
  }
  return Path();
}

Path _starPath({bool small = false}) {
  if (small) {
    final s = Path()
      ..moveTo(50, 24)
      ..lineTo(55.36, 33.07)
      ..lineTo(65.56, 30.44)
      ..lineTo(62.93, 40.64)
      ..lineTo(72, 46)
      ..lineTo(62.93, 51.36)
      ..lineTo(65.56, 61.56)
      ..lineTo(55.36, 58.93)
      ..lineTo(50, 68)
      ..lineTo(44.64, 58.93)
      ..lineTo(34.44, 61.56)
      ..lineTo(37.07, 51.36)
      ..lineTo(28, 46)
      ..lineTo(37.07, 40.64)
      ..lineTo(34.44, 30.44)
      ..lineTo(44.64, 33.07)
      ..close();
    return s;
  }
  final p = Path()
    ..moveTo(50, 25.5)
    ..lineTo(54.97, 33.99)
    ..lineTo(64.5, 31.5)
    ..lineTo(62.01, 41.03)
    ..lineTo(70.5, 46)
    ..lineTo(62.01, 50.97)
    ..lineTo(64.5, 60.5)
    ..lineTo(54.97, 58.01)
    ..lineTo(50, 66.5)
    ..lineTo(45.03, 58.01)
    ..lineTo(35.5, 60.5)
    ..lineTo(37.99, 50.97)
    ..lineTo(29.5, 46)
    ..lineTo(37.99, 41.03)
    ..lineTo(35.5, 31.5)
    ..lineTo(45.03, 33.99)
    ..close();
  return p;
}

Path _centrePath() {
  final p = Path()
    ..moveTo(50, 42)
    ..lineTo(52.5, 46)
    ..lineTo(50, 50)
    ..lineTo(47.5, 46)
    ..close();
  return p;
}

Path _roadPath() {
  final p = Path()
    ..moveTo(32.5, 85.5)
    ..cubicTo(37, 76.2, 44.2, 69.6, 53, 65.2)
    ..lineTo(55.8, 68.4)
    ..cubicTo(48.6, 72.6, 43.4, 78.6, 40.6, 85.8)
    ..close();
  return p;
}

Path _leafPath() {
  final p = Path()
    ..moveTo(45.2, 86.6)
    ..cubicTo(52.6, 71.2, 66.6, 60.2, 84.4, 55.6)
    ..cubicTo(83.4, 71.8, 69.6, 85.6, 45.2, 86.6)
    ..close();
  return p;
}
