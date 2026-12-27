import 'package:flutter/foundation.dart';

import '../../../core/data/backend.dart';

/// A message the server wrote for this user (booking updates, complaint
/// results, trip reviews). Its text is English only.
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.data = const {},
  });

  final String id, type, title, body;
  final DateTime createdAt;
  final bool isRead;

  /// Ids of what the message is about, e.g. `order_id`.
  final Map<String, Object?> data;

  AppNotification asRead() =>
      AppNotification(id: id, type: type, title: title, body: body, createdAt: createdAt, isRead: true, data: data);

  factory AppNotification.fromJson(Map<String, Object?> j) => AppNotification(
        id: '${j['id']}',
        type: j['type'] as String? ?? '',
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
        createdAt: DateTime.parse(j['created_at']! as String).toLocal(),
        isRead: j['is_read'] == true,
        data: switch (j['data']) { final Map m => Map<String, Object?>.from(m), _ => const {} },
      );
}

abstract interface class NotificationSource {
  Future<List<AppNotification>> load();
  Future<void> markRead(String id);
}

class SupabaseNotificationSource implements NotificationSource {
  const SupabaseNotificationSource();

  @override
  Future<List<AppNotification>> load() => Backend.asUser((db) async {
        final rows = await db
            .from('notifications')
            .select('id, type, title, body, data, is_read, created_at')
            .eq('user_id', db.auth.currentUser!.id)
            .order('created_at', ascending: false)
            .limit(100);
        return [for (final r in rows) AppNotification.fromJson(r)];
      });

  @override
  Future<void> markRead(String id) =>
      Backend.asUser((db) => db.from('notifications').update({'is_read': true}).eq('id', id));
}

abstract final class NotificationInbox {
  @visibleForTesting
  static NotificationSource? debugSource;

  /// Null when there is no signed-in user whose inbox could be read.
  static NotificationSource? get source =>
      debugSource ?? (Backend.isSignedIn ? const SupabaseNotificationSource() : null);
}
