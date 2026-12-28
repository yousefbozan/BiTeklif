import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../data/notification_repository.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _repository = NotificationRepository();

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  void _open(AppNotification item) {
    if (item.isUnread) _guard(() => _repository.markRead(item.id));
    final route = item.route;
    if (route != null) context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Bildirimler',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Tümünü okundu işaretle',
            onPressed: () => _guard(_repository.markAllRead),
            icon: const Icon(Icons.done_all_rounded),
          ),
        ],
      ),
      body: SessionGate(
        description: 'Bildirimlerinizi görmek için giriş yapın.',
        builder: (_) => LiveStream<List<AppNotification>>(
          create: _repository.watch,
          builder: (context, items) {
            if (items.isEmpty) {
              return const AppStateView(
                icon: Icons.notifications_none_rounded,
                title: 'Bildiriminiz yok',
                description:
                    'Teklif, servis ve mesaj gelişmeleri burada görünecek.',
              );
            }
            return ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, index) => _tile(items[index]),
            );
          },
        ),
      ),
    );
  }

  Widget _tile(AppNotification item) {
    return ListTile(
      tileColor: item.isUnread ? const Color(0xFFEAF1FF) : AppColors.white,
      onTap: () => _open(item),
      leading: Icon(
        switch (item.type) {
          'request' || 'quote' => Icons.receipt_long_outlined,
          'service' => Icons.build_outlined,
          'valet' => Icons.local_taxi_outlined,
          'towing' => Icons.local_shipping_outlined,
          'message' => Icons.chat_bubble_outline_rounded,
          _ => Icons.notifications_none_rounded,
        },
        color: AppColors.blue,
      ),
      title: Text(item.title,
          style: TextStyle(
              fontWeight: item.isUnread ? FontWeight.w800 : FontWeight.w600)),
      subtitle: Text([
        item.body,
        if (item.createdAt != null) formatDateTime(item.createdAt!),
      ].join('\n')),
      isThreeLine: true,
    );
  }
}
