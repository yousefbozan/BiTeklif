import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/supabase/supabase_config.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.payload = const {},
    this.readAt,
    this.createdAt,
  });

  final String id, type, title, body;
  final Map<String, dynamic> payload;
  final DateTime? readAt, createdAt;

  bool get isUnread => readAt == null;

  /// The screen this notification is about, or null when it has none.
  String? get route {
    String? id(String key) {
      final value = payload[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    return switch (type) {
      'request' when id('business_id') != null =>
        '/workspace/requests?business=${id('business_id')}',
      'quote' when id('request_id') != null =>
        '/screen/29?id=${id('request_id')}',
      'service' when id('service_job_id') != null =>
        '/service-tracking/${id('service_job_id')}',
      'message' when id('conversation_id') != null =>
        '/screen/38?id=${id('conversation_id')}',
      'valet' => '/screen/54',
      'towing' => '/screen/14',
      _ => null,
    };
  }

  factory AppNotification.fromMap(Map<String, dynamic> data) => AppNotification(
        id: data['id'] as String,
        type: data['notification_type'] as String? ?? '',
        title: data['title'] as String? ?? '',
        body: data['body'] as String? ?? '',
        payload: data['payload'] is Map
            ? Map<String, dynamic>.from(data['payload'] as Map)
            : const {},
        readAt: DateTime.tryParse(data['read_at'] as String? ?? ''),
        createdAt: DateTime.tryParse(data['created_at'] as String? ?? ''),
      );
}

class NotificationRepository {
  NotificationRepository({SupabaseClient? client}) : _override = client;

  final SupabaseClient? _override;

  SupabaseClient get _client =>
      _override ??
      SupabaseConfig.client ??
      (throw StateError('Supabase yapılandırması eksik.'));

  String get _uid =>
      _client.auth.currentUser?.id ??
      (throw StateError('Aktif Supabase oturumu bulunamadı.'));

  Stream<List<AppNotification>> watch() => _client
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', _uid)
      .order('created_at', ascending: false)
      .limit(100)
      .map((rows) => rows.map(AppNotification.fromMap).toList());

  Future<void> markRead(String id) => _markRead(id: id);

  Future<void> markAllRead() => _markRead();

  Future<void> _markRead({String? id}) async {
    try {
      var query = _client
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('user_id', _uid)
          .isFilter('read_at', null);
      if (id != null) query = query.eq('id', id);
      await query;
    } catch (error) {
      throw StateError(friendlyError(error));
    }
  }
}
