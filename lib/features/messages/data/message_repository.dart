import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/supabase/supabase_config.dart';

class ConversationSummary {
  const ConversationSummary({
    required this.id,
    required this.title,
    required this.unreadCount,
    this.serviceJobId,
    this.subtitle,
    this.lastMessage,
    this.lastMessageAt,
  });

  final String id, title;
  final int unreadCount;
  final String? serviceJobId, subtitle, lastMessage;
  final DateTime? lastMessageAt;

  factory ConversationSummary.fromMap(Map<String, dynamic> data) =>
      ConversationSummary(
        id: data['id'] as String,
        title: data['title'] as String? ?? 'Servis görüşmesi',
        unreadCount: (data['unread_count'] as num?)?.toInt() ?? 0,
        serviceJobId: data['service_job_id'] as String?,
        subtitle: data['subtitle'] as String?,
        lastMessage: data['last_message'] as String?,
        lastMessageAt:
            DateTime.tryParse(data['last_message_at'] as String? ?? ''),
      );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.body,
    this.createdAt,
  });

  final String id, senderId, body;
  final DateTime? createdAt;

  factory ChatMessage.fromMap(Map<String, dynamic> data) => ChatMessage(
        id: data['id'] as String,
        senderId: data['sender_id'] as String? ?? '',
        body: data['body'] as String? ?? '',
        createdAt: DateTime.tryParse(data['created_at'] as String? ?? ''),
      );
}

class MessageRepository {
  MessageRepository({SupabaseClient? client}) : _override = client;

  static const maxLength = 2000;

  final SupabaseClient? _override;

  SupabaseClient get _client =>
      _override ??
      SupabaseConfig.client ??
      (throw StateError('Supabase yapılandırması eksik.'));

  String get uid =>
      _client.auth.currentUser?.id ??
      (throw StateError('Aktif Supabase oturumu bulunamadı.'));

  Future<List<ConversationSummary>> fetchConversations() async {
    final rows = await _client.rpc('list_my_conversations') as List;
    return rows
        .cast<Map<String, dynamic>>()
        .map(ConversationSummary.fromMap)
        .toList();
  }

  /// Newest first.
  Stream<List<ChatMessage>> watchMessages(String conversationId) => _client
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('conversation_id', conversationId)
      .order('created_at', ascending: false)
      .limit(200)
      .map((rows) => rows.map(ChatMessage.fromMap).toList());

  Future<void> send(String conversationId, String body) async {
    final text = body.trim();
    if (text.isEmpty) return;
    try {
      await _client.from('messages').insert({
        'conversation_id': conversationId,
        'sender_id': uid,
        'body': text,
      });
    } catch (error) {
      throw StateError(friendlyError(error));
    }
  }

  Future<void> markRead(String conversationId) => _client.rpc(
      'mark_conversation_read',
      params: {'p_conversation_id': conversationId});
}
