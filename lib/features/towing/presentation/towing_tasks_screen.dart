import 'package:flutter/material.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/form_sheet.dart';
import '../data/towing_repository.dart';

/// Operator side: open requests to quote and the company's accepted jobs.
class TowingTasksScreen extends StatefulWidget {
  const TowingTasksScreen({super.key});

  @override
  State<TowingTasksScreen> createState() => _TowingTasksScreenState();
}

class _TowingTasksScreenState extends State<TowingTasksScreen> {
  final _repository = TowingRepository();
  bool _busy = false;

  Future<void> _advance(
      TowingTask task, String status, Future<void> Function() reload) async {
    setState(() => _busy = true);
    try {
      await _repository.advance(task.request.id, status);
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
    await reload();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _offer(TowingTask task, Future<void> Function() reload) async {
    final sent = await showFormSheet(
      context,
      title: 'Çekici teklifi',
      fields: [
        SheetField(
          key: 'price',
          label: 'Fiyat (₺)',
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          validate: (value) => (parsePrice(value) ?? 0) <= 0
              ? 'Geçerli bir tutar girin.'
              : null,
        ),
        SheetField(
          key: 'eta',
          label: 'Tahmini varış (dakika)',
          keyboard: TextInputType.number,
          validate: (value) {
            final minutes = int.tryParse(value.trim());
            return minutes == null || minutes < 1 || minutes > 1440
                ? '1 ile 1440 arasında bir süre girin.'
                : null;
          },
        ),
      ],
      submitLabel: 'Teklif gönder',
      onSubmit: (values) => _repository.submitOffer(
        requestId: task.request.id,
        price: parsePrice(values['price']!)!,
        etaMinutes: int.parse(values['eta']!),
      ),
    );
    if (sent) await reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context, fallback: '/workspace/tow-truck'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Çekici işleri',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SessionGate(
        builder: (_) => AsyncLoader<List<TowingTask>>(
          load: _repository.fetchTasks,
          builder: (context, tasks, reload) {
            if (tasks.isEmpty) {
              return const AppStateView(
                icon: Icons.local_shipping_outlined,
                title: 'Açık çekici talebi yok',
                description:
                    'Yeni talepler burada listelenir. Yenilemek için aşağı çekin.',
              );
            }
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              itemCount: tasks.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) => _task(tasks[index], reload),
            );
          },
        ),
      ),
    );
  }

  Widget _task(TowingTask task, Future<void> Function() reload) {
    final request = task.request;
    final next = task.isMine ? nextTowingStatus(request.status) : null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${request.currentAddress} → ${request.targetAddress}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text([
              if (task.reason != null) task.reason!,
              if (task.vehicleLabel != null) task.vehicleLabel!,
              if (request.createdAt != null) formatDateTime(request.createdAt!),
            ].join(' • ')),
            if (request.description != null) Text(request.description!),
            if (task.customerPhone != null)
              Text('Müşteri: ${task.customerPhone}'),
            const SizedBox(height: 6),
            Text(
              task.isMine
                  ? towingStatusLabel(request.status)
                  : switch (task.offerStatus) {
                      'pending' =>
                        'Teklifiniz yanıt bekliyor: ${formatPrice(task.offerPrice ?? 0)}',
                      'rejected' => 'Önceki teklifiniz seçilmedi',
                      _ => 'Teklif bekliyor',
                    },
              style: const TextStyle(
                  color: AppColors.blue, fontWeight: FontWeight.w700),
            ),
            if (task.canOffer) ...[
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _busy ? null : () => _offer(task, reload),
                child: const Text('Teklif ver'),
              ),
            ],
            if (next != null) ...[
              const SizedBox(height: 10),
              FilledButton.tonal(
                onPressed: _busy ? null : () => _advance(task, next, reload),
                child: Text(towingStatusLabel(next)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
