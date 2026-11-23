import 'package:flutter/foundation.dart';

/// An amount of Jordanian dinars stored as whole fils (1 JOD = 1000 fils).
///
/// JOD has three decimal places (ISO 4217), so money is never a `double`.
@immutable
class Jod implements Comparable<Jod> {
  const Jod.fils(this.fils);

  /// [dinars] whole dinars.
  const Jod.dinars(int dinars) : fils = dinars * 1000;

  static const zero = Jod.fils(0);

  final int fils;

  Jod operator +(Jod other) => Jod.fils(fils + other.fils);
  Jod operator -(Jod other) => Jod.fils(fils - other.fils);
  Jod operator *(int times) => Jod.fils(fils * times);
  bool operator >(Jod other) => fils > other.fils;
  bool operator <(Jod other) => fils < other.fils;

  bool get isZero => fils == 0;
  bool get isNegative => fils < 0;

  /// [percent] of this amount (0–100, may be fractional), rounded half-up
  /// to the nearest fils.
  Jod percent(num percent) => Jod.fils((fils * percent / 100).round());

  Jod clamp(Jod min, Jod max) =>
      fils < min.fils ? min : (fils > max.fils ? max : this);

  /// "20", "20.50" or "20.125" — no trailing fils when they are zero.
  String get amount {
    final whole = fils ~/ 1000;
    final rest = (fils % 1000).abs();
    if (rest == 0) return '$whole';
    if (rest % 10 == 0) return '$whole.${(rest ~/ 10).toString().padLeft(2, '0')}';
    return '$whole.${rest.toString().padLeft(3, '0')}';
  }

  /// "JOD 20" in English, "20 د.أ" in Arabic.
  String label({bool arabic = false}) => arabic ? '$amount د.أ' : 'JOD $amount';

  @override
  int compareTo(Jod other) => fils.compareTo(other.fils);

  @override
  bool operator ==(Object other) => other is Jod && other.fils == fils;

  @override
  int get hashCode => fils.hashCode;

  @override
  String toString() => 'JOD $amount';
}
