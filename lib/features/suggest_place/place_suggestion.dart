import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/demo/demo_mode.dart';

/// Review status of a suggestion. [draft] = saved on this device only.
enum SuggestionStatus { draft, submitted, underReview, infoNeeded, approved, rejected }

@immutable
class PlaceSuggestion {
  const PlaceSuggestion({
    required this.id,
    required this.placeName,
    required this.area,
    required this.description,
    required this.story,
    required this.email,
    required this.status,
    required this.createdAt,
    this.latitude,
    this.longitude,
    this.guideName,
    this.guideContact,
    this.photoCount = 0,
    this.reviewNote,
  });

  final String id;
  final String placeName, area, description, story, email;
  final double? latitude, longitude;
  final String? guideName, guideContact;
  final int photoCount;
  final SuggestionStatus status;
  final DateTime createdAt;
  final String? reviewNote;

  static SuggestionStatus statusFrom(String? s) => switch (s) {
        'submitted' => SuggestionStatus.submitted,
        'under_review' => SuggestionStatus.underReview,
        'info_needed' => SuggestionStatus.infoNeeded,
        'approved' => SuggestionStatus.approved,
        'rejected' => SuggestionStatus.rejected,
        _ => SuggestionStatus.draft,
      };

  factory PlaceSuggestion.fromJson(Map<String, Object?> j) => PlaceSuggestion(
        id: j['id'] as String,
        placeName: j['place_name'] as String? ?? '',
        area: j['area'] as String? ?? '',
        description: j['description'] as String? ?? '',
        story: j['story'] as String? ?? '',
        email: j['contact_email'] as String? ?? '',
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        guideName: j['guide_name'] as String?,
        guideContact: j['guide_contact'] as String?,
        photoCount: ((j['photo_count'] as num?) ?? 0).toInt(),
        status: statusFrom(j['status'] as String?),
        createdAt: DateTime.parse((j['created_at'] as String?) ?? DateTime.now().toUtc().toIso8601String()).toLocal(),
        reviewNote: j['review_note'] as String?,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'place_name': placeName,
        'area': area,
        'description': description,
        'story': story,
        'contact_email': email,
        'latitude': latitude,
        'longitude': longitude,
        'guide_name': guideName,
        'guide_contact': guideContact,
        'photo_count': photoCount,
        'status': switch (status) {
          SuggestionStatus.underReview => 'under_review',
          SuggestionStatus.infoNeeded => 'info_needed',
          _ => status.name,
        },
        'created_at': createdAt.toUtc().toIso8601String(),
        'review_note': reviewNote,
      };
}

/// Form validation shared by the screen and tests.
abstract final class SuggestionValidator {
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? name(String v) => v.trim().length < 3 ? 'name' : null;
  static String? area(String v) => v.trim().isEmpty ? 'area' : null;
  static String? description(String v) => v.trim().length < 20 ? 'description' : null;
  static String? email(String v) => _email.hasMatch(v.trim()) ? null : 'email';

  /// Guide contact is optional, but if a guide name is given a way to reach
  /// them is not required — only checked for obvious junk.
  static String? guideContact(String v) => v.trim().isNotEmpty && v.trim().length < 5 ? 'guide_contact' : null;
}

/// Sends suggestions to Supabase (`place_suggestions` + private bucket
/// `place-suggestion-photos`) or keeps them on this device as drafts when
/// that backend is not deployed / the user is signed out or in demo mode.
class PlaceSuggestionRepository extends ChangeNotifier {
  PlaceSuggestionRepository._();
  static final instance = PlaceSuggestionRepository._();
  static const _uuid = Uuid();

  List<PlaceSuggestion> _items = const [];
  String? _loadedFor;
  List<PlaceSuggestion> get items => _items;

  static String get _owner => DemoMode.onboardingUserId() ?? 'guest';
  static String _key(String o) => 'place_suggestions_v1_$o';

  SupabaseClient? get _db {
    if (DemoMode.isActive || DemoMode.currentUserId() == null) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<void> load() async {
    final owner = _owner;
    final prefs = await SharedPreferences.getInstance();
    var local = <PlaceSuggestion>[];
    final raw = prefs.getString(_key(owner));
    if (raw != null) {
      try {
        local = [for (final e in jsonDecode(raw) as List) PlaceSuggestion.fromJson(Map<String, Object?>.from(e as Map))];
      } on Object {
        local = [];
      }
    }
    var server = <PlaceSuggestion>[];
    final db = _db;
    if (db != null) {
      try {
        final rows = await db.from('place_suggestions').select().order('created_at', ascending: false);
        server = [for (final r in rows) PlaceSuggestion.fromJson(r)];
      } on Object {
        server = [];
      }
    }
    _items = [...server, ...local];
    _loadedFor = owner;
    notifyListeners();
  }

  Future<void> ensureLoaded() async {
    if (_loadedFor != _owner) await load();
  }

  /// Submits [s] with optional photos. Returns the stored suggestion; its
  /// status is [SuggestionStatus.submitted] only when the server accepted it.
  Future<PlaceSuggestion> submit(PlaceSuggestion s, List<(String, Uint8List)> photos) async {
    final db = _db;
    if (db != null) {
      try {
        final uid = DemoMode.currentUserId()!;
        final row = await db
            .from('place_suggestions')
            .insert({...s.toJson()..remove('id')..remove('created_at')..remove('review_note'), 'status': 'submitted', 'user_id': uid, 'photo_count': photos.length})
            .select()
            .single();
        final saved = PlaceSuggestion.fromJson(row);
        for (var i = 0; i < photos.length; i++) {
          final (name, bytes) = photos[i];
          final ext = name.contains('.') ? name.split('.').last.toLowerCase() : 'jpg';
          // Private bucket; path starts with the owner's id (see migration).
          await db.storage.from('place-suggestion-photos').uploadBinary('$uid/${saved.id}/$i.$ext', bytes);
        }
        _items = [saved, ..._items];
        notifyListeners();
        return saved;
      } on PostgrestException {
        // Table not deployed or rejected by RLS: keep it as a device draft.
      } on StorageException {
        // Suggestion saved, photo upload failed: still submitted.
        await load();
        final found = _items.where((e) => e.placeName == s.placeName && e.status != SuggestionStatus.draft);
        if (found.isNotEmpty) return found.first;
      } on Object {
        // Offline.
      }
    }
    final draft = PlaceSuggestion.fromJson({
      ...s.toJson(),
      'id': 'local-${_uuid.v4()}',
      'status': 'draft',
      'photo_count': photos.length,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    _items = [draft, ..._items];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(_owner),
      jsonEncode([for (final e in _items.where((e) => e.id.startsWith('local-'))) e.toJson()]),
    );
    notifyListeners();
    return draft;
  }
}
