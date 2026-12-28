import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../data/message_repository.dart';

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Mesajlar',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SessionGate(
        description: 'Mesajlarınızı görmek için giriş yapın.',
        builder: (_) => AsyncLoader<List<ConversationSummary>>(
          load: MessageRepository().fetchConversations,
          builder: (context, items, reload) {
            if (items.isEmpty) {
              return const AppStateView(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Henüz mesajınız yok',
                description:
                    'Teklif kabul edildikten sonra iş takibi ekranından servisle yazışabilirsiniz.',
              );
            }
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, index) => _tile(context, items[index], reload),
            );
          },
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, ConversationSummary item,
      Future<void> Function() reload) {
    return ListTile(
      tileColor: AppColors.white,
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFEAF1FF),
        child: Icon(Icons.build_outlined, color: AppColors.blue),
      ),
      title: Text(item.title,
          style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(
        [
          if ((item.subtitle ?? '').isNotEmpty) item.subtitle!,
          item.lastMessage ?? 'Henüz mesaj yazılmadı',
        ].join('\n'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: item.unreadCount > 0
          ? Badge(label: Text('${item.unreadCount}'))
          : null,
      onTap: () async {
        await context.push('/screen/38?id=${item.id}');
        await reload();
      },
    );
  }
}

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final _repository = MessageRepository();
  final _input = TextEditingController();
  String _title = 'Görüşme';
  String? _lastRead;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadTitle();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _loadTitle() async {
    try {
      for (final item in await _repository.fetchConversations()) {
        if (item.id == widget.conversationId && mounted) {
          setState(() => _title = item.title);
        }
      }
    } catch (_) {
      // The message list reports the failure; the generic title stays.
    }
  }

  void _markRead(List<ChatMessage> messages) {
    if (messages.isEmpty || messages.first.id == _lastRead) return;
    _lastRead = messages.first.id;
    // Best effort: the badge is corrected the next time the chat is opened.
    _repository.markRead(widget.conversationId).ignore();
  }

  Future<void> _send() async {
    if (_sending || _input.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await _repository.send(widget.conversationId, _input.text);
      _input.clear();
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context, fallback: '/screen/38'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title:
            Text(_title, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SessionGate(
        builder: (_) => SafeArea(
          child: Column(
            children: [
              Expanded(
                child: LiveStream<List<ChatMessage>>(
                  create: () =>
                      _repository.watchMessages(widget.conversationId),
                  builder: (context, messages) {
                    _markRead(messages);
                    if (messages.isEmpty) {
                      return const AppStateView(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'İlk mesajı siz yazın',
                      );
                    }
                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: messages.length,
                      itemBuilder: (_, index) => _bubble(messages[index]),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: MessageRepository.maxLength,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                            hintText: 'Mesaj yazın', counterText: ''),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Gönder',
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.send_rounded,
                          color: AppColors.blue),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bubble(ChatMessage message) {
    final mine = message.senderId == _repository.uid;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        decoration: BoxDecoration(
          color: mine ? AppColors.navy : AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message.body,
                style: TextStyle(
                    color: mine ? Colors.white : AppColors.textPrimary)),
            if (message.createdAt != null)
              Text(formatDateTime(message.createdAt!),
                  style: TextStyle(
                      fontSize: 10,
                      color:
                          mine ? Colors.white70 : AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
