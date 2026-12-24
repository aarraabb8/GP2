import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../../core/demo/demo_box.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_mode.dart';

enum ExperienceStatus { checking, added }

/// Something the traveller tried and documented with a photo.
@immutable
class ExperienceRecord {
  const ExperienceRecord({
    required this.id,
    required this.itemId,
    required this.titleEn,
    required this.titleAr,
    required this.placeEn,
    required this.placeAr,
    required this.date,
    required this.savedAt,
    required this.status,
    this.note,
    this.photoHash,
    this.photo,
  });

  final String id, itemId, titleEn, titleAr, placeEn, placeAr;
  final DateTime date, savedAt;
  final ExperienceStatus status;
  final String? note;

  /// SHA-256 of the original photo: the same photo counts once.
  final String? photoHash;

  /// Small base64 copy for this device. Null for sample records.
  final String? photo;

  ExperienceRecord withStatus(ExperienceStatus s) => ExperienceRecord(
        id: id, itemId: itemId, titleEn: titleEn, titleAr: titleAr, placeEn: placeEn, placeAr: placeAr,
        date: date, savedAt: savedAt, status: s, note: note, photoHash: photoHash, photo: photo,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'item': itemId,
        'title_en': titleEn,
        'title_ar': titleAr,
        'place_en': placeEn,
        'place_ar': placeAr,
        'date': date.toUtc().toIso8601String(),
        'saved_at': savedAt.toUtc().toIso8601String(),
        'status': status.name,
        'note': note,
        'photo_hash': photoHash,
        'photo': photo,
      };

  static ExperienceRecord fromJson(Map<String, Object?> j) => ExperienceRecord(
        id: j['id']! as String,
        itemId: j['item']! as String,
        titleEn: j['title_en']! as String,
        titleAr: j['title_ar']! as String,
        placeEn: j['place_en']! as String,
        placeAr: j['place_ar']! as String,
        date: DateTime.parse(j['date']! as String).toLocal(),
        savedAt: DateTime.parse(j['saved_at']! as String).toLocal(),
        status: ExperienceStatus.values.byName(j['status']! as String),
        note: j['note'] as String?,
        photoHash: j['photo_hash'] as String?,
        photo: j['photo'] as String?,
      );
}

/// Why an experience was not saved.
enum ExperienceIssue { samePhoto, sameDay, future, unavailable }

/// Documented experiences. DEMO ONLY today: on a real account somebody at
/// JordanSide has to look at the photo, and the server has no table for it
/// yet, so [available] is false there.
class ExperienceStore extends ChangeNotifier {
  ExperienceStore._();
  static final ExperienceStore instance = ExperienceStore._();
  static const _box = 'experiences_v2';

  List<ExperienceRecord> _records = const [];
  bool _loaded = false;

  bool get available => DemoMode.isActive;

  /// Newest first.
  List<ExperienceRecord> get records =>
      available ? ([..._records]..sort((a, b) => b.savedAt.compareTo(a.savedAt))) : const [];
  ExperienceRecord? byId(String id) => records.where((r) => r.id == id).firstOrNull;

  Future<void> ensureLoaded() async {
    if (!available || _loaded) return;
    final j = await DemoBox.read(_box);
    if (_loaded) return;
    try {
      _records = [
        for (final r in (j?['records'] as List? ?? const [])) ExperienceRecord.fromJson(Map<String, Object?>.from(r as Map)),
      ];
    } on Object {
      _records = const [];
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save() => DemoBox.write(_box, {'records': [for (final r in _records) r.toJson()]});

  /// Saves an experience for checking. Nothing is added to the passport or to
  /// the points until [demoFinishCheck].
  Future<(ExperienceIssue?, ExperienceRecord?)> submit({
    required String itemId,
    required String titleEn,
    required String titleAr,
    required String placeEn,
    required String placeAr,
    required DateTime date,
    required Uint8List photoBytes,
    String? photo,
    String? note,
  }) async {
    if (!available) return (ExperienceIssue.unavailable, null);
    await ensureLoaded();
    final now = DemoClock.now();
    if (date.isAfter(now)) return (ExperienceIssue.future, null);
    final hash = sha256.convert(photoBytes).toString();
    if (_records.any((r) => r.photoHash == hash)) return (ExperienceIssue.samePhoto, null);
    bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
    if (_records.any((r) => r.itemId == itemId && sameDay(r.date, date))) return (ExperienceIssue.sameDay, null);
    final trimmed = note?.trim() ?? '';
    final r = ExperienceRecord(
      id: 'x${now.microsecondsSinceEpoch}',
      itemId: itemId,
      titleEn: titleEn,
      titleAr: titleAr,
      placeEn: placeEn,
      placeAr: placeAr,
      date: date,
      savedAt: now,
      status: ExperienceStatus.checking,
      note: trimmed.isEmpty ? null : trimmed,
      photoHash: hash,
      photo: photo,
    );
    _records = [..._records, r];
    notifyListeners();
    await _save();
    return (null, r);
  }

  /// DEMO: plays the person who checks the photo.
  Future<void> demoFinishCheck(String id) async {
    if (byId(id)?.status != ExperienceStatus.checking) return;
    _records = [for (final r in _records) r.id == id ? r.withStatus(ExperienceStatus.added) : r];
    notifyListeners();
    await _save();
  }

  Future<void> demoSeed(List<ExperienceRecord> samples) async {
    if (!available) return;
    _records = [...samples];
    _loaded = true;
    await _save();
    notifyListeners();
  }

  void clear() {
    _records = const [];
    _loaded = false;
  }
}
