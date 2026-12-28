import 'package:flutter/material.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import 'package:king_auto/features/king_ai/data/king_ai_client.dart';

class KingAiChatScreen extends StatefulWidget {
  const KingAiChatScreen({super.key});

  @override
  State<KingAiChatScreen> createState() => _KingAiChatScreenState();
}

class _KingAiChatScreenState extends State<KingAiChatScreen> {
  final _client = KingAiClient();
  final _input = TextEditingController();
  final _scrollController = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _sending = false;

  @override
  void dispose() {
    _client.close();
    _input.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? prompt]) async {
    final text = (prompt ?? _input.text).trim();
    if (text.isEmpty || _sending) return;
    final availability = KingAiClient.availability;
    if (availability != KingAiAvailability.ready) {
      showMessage(context, availability.message);
      return;
    }
    if (text.length > KingAiClient.maxMessageChars) {
      showMessage(context,
          'Mesaj en fazla ${KingAiClient.maxMessageChars} karakter olabilir.');
      return;
    }
    _input.clear();
    setState(() {
      _sending = true;
      _messages.add({'role': 'user', 'content': text});
      _messages.add({'role': 'assistant', 'content': ''});
    });
    try {
      // Error bubbles are for the user only and never reach the model.
      final contextMessages = [
        for (final message in _messages)
          if (message['content']!.isNotEmpty && message['failed'] == null)
            {'role': message['role']!, 'content': message['content']!}
      ];
      await for (final delta in _client.streamReply(contextMessages)) {
        if (!mounted) return;
        setState(() => _messages.last['content'] = '${_messages.last['content']}$delta');
        _scrollToBottom();
      }
      if (mounted && _messages.last['content']!.isEmpty) {
        throw const KingAiException('King AI boş yanıt döndürdü. Tekrar deneyin.');
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          final partial = _messages.last['content']!;
          final reason = error is KingAiException
              ? error.message
              : 'Bağlantı kurulamadı. Lütfen tekrar deneyin.';
          _messages.last['content'] =
              partial.isEmpty ? reason : '$partial\n\n$reason';
          _messages.last['failed'] = 'true';
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Row(children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: Color(0xFFEAF1FF),
            child: Icon(Icons.build_rounded, color: AppColors.blue, size: 19),
          ),
          SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('King AI', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text('SanAİ360 araç asistanı', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ]),
        ]),
      ),
      body: Column(children: [
        Expanded(
          child: _messages.isEmpty
              ? _welcome()
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) => _Bubble(message: _messages[index]),
                ),
        ),
        if (_sending)
          const LinearProgressIndicator(minHeight: 2, color: AppColors.blue),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Aracınızla ilgili sorun...',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : () => _send(),
                style: IconButton.styleFrom(backgroundColor: AppColors.navy, foregroundColor: Colors.white),
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _welcome() => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.record_voice_over_outlined, color: AppColors.blue, size: 42),
            const SizedBox(height: 14),
            const Text('Aracınız için buradayım', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            const Text('Belirtileri anlatın; olası nedenleri ve güvenli sonraki adımları birlikte değerlendirelim.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, height: 1.4)),
            if (KingAiClient.availability != KingAiAvailability.ready) ...[
              const SizedBox(height: 14),
              Text(KingAiClient.availability.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Color(0xFF92400E), fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 20),
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
              _PromptChip(label: 'Aracımı analiz et', onTap: () => _send('Aracımı analiz et')),
              _PromptChip(label: 'Arıza danışmanı', onTap: () => _send('Arıza danışmanı')),
              _PromptChip(label: 'Uzun yol kontrolü', onTap: () => _send('Uzun yol öncesi kontrol listesi hazırla')),
            ]),
            const SizedBox(height: 18),
            const Text('Bilgilendirme amaçlıdır; kesin teşhis için profesyonel servise danışın.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ]),
        ),
      );
}

class _PromptChip extends StatelessWidget {
  const _PromptChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ActionChip(
        label: Text(label),
        onPressed: onTap,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.border),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});
  final Map<String, String> message;

  @override
  Widget build(BuildContext context) {
    final isUser = message['role'] == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .82),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(
          color: isUser ? AppColors.navy : Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(message['content']!.isEmpty ? 'Yanıt hazırlanıyor…' : message['content']!,
            style: TextStyle(color: isUser ? Colors.white : AppColors.textPrimary, height: 1.4)),
      ),
    );
  }
}
