import 'package:flutter/material.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/form_sheet.dart';
import '../data/valet_model.dart';
import '../data/valet_repository.dart';

/// Driver side: open requests to claim and the caller's own tasks.
class ValetTasksScreen extends StatefulWidget {
  const ValetTasksScreen({super.key});

  @override
  State<ValetTasksScreen> createState() => _ValetTasksScreenState();
}

class _ValetTasksScreenState extends State<ValetTasksScreen> {
  final _repository = ValetRepository();
  bool _busy = false;

  Future<void> _run(
      Future<void> Function() action, Future<void> Function() reload) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
    await reload();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _handover(
      ValetTask task, bool pickup, Future<void> Function() reload) async {
    final minimum = pickup ? 0 : task.pickupMileage ?? 0;
    final saved = await showFormSheet(
      context,
      title: pickup ? 'Araç teslim alma' : 'Aracı geri teslim etme',
      description: 'Bu kayıt müşterinin onayına sunulur.',
      fields: [
        SheetField(
          key: 'mileage',
          label: 'Kilometre',
          keyboard: TextInputType.number,
          validate: (value) {
            final mileage = int.tryParse(value.trim());
            if (mileage == null || mileage < 0) {
              return 'Geçerli kilometre girin.';
            }
            return mileage < minimum
                ? 'Teslim alma kilometresinden ($minimum) düşük olamaz.'
                : null;
          },
        ),
        const SheetField(key: 'fuel', label: 'Yakıt seviyesi', hint: 'örn. 1/2'),
        const SheetField(
            key: 'damage',
            label: 'Hasar notu (varsa)',
            maxLines: 3,
            maxLength: 500),
      ],
      confirmation: pickup
          ? 'Araç anahtarını müşteriden teslim aldım.'
          : 'Aracı ve anahtarı müşteriye teslim ettim.',
      submitLabel: pickup ? 'Teslim almayı onayla' : 'Teslimi onayla',
      onSubmit: (values) => pickup
          ? _repository.confirmPickup(task.id,
              mileage: int.parse(values['mileage']!),
              keyHandedOver: true,
              fuelLevel: values['fuel'],
              damageNotes: values['damage'])
          : _repository.confirmReturn(task.id,
              mileage: int.parse(values['mileage']!),
              fuelLevel: values['fuel'],
              damageNotes: values['damage']),
    );
    if (saved) await reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context, fallback: '/workspace/valet'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Vale görevleri',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SessionGate(
        builder: (_) => AsyncLoader<List<ValetTask>>(
          load: _repository.fetchTasks,
          builder: (context, tasks, reload) {
            if (tasks.isEmpty) {
              return const AppStateView(
                icon: Icons.local_taxi_outlined,
                title: 'Vale görevi yok',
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

  Widget _task(ValetTask task, Future<void> Function() reload) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${task.pickupAddress} → ${task.destination}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text([
              if (task.vehicleLabel != null) task.vehicleLabel!,
              if (task.plate != null) task.plate!,
              if (task.scheduledAt != null) formatDateTime(task.scheduledAt!),
            ].join(' • ')),
            if (task.contactPhone != null) Text('Telefon: ${task.contactPhone}'),
            if (task.pickupNote != null) Text('Not: ${task.pickupNote}'),
            const SizedBox(height: 6),
            Text(
                task.isMine
                    ? valetStatusLabel(task.status)
                    : 'Açık talep • Telefon ve plaka görevi alınca görünür',
                style: const TextStyle(
                    color: AppColors.blue, fontWeight: FontWeight.w700)),
            if (!task.isMine)
              _action('Görevi al',
                  () => _run(() => _repository.claimTask(task.id), reload)),
            if (task.isMine && task.status == 'assigned')
              _action('Aracı teslim al', () => _handover(task, true, reload)),
            if (task.isMine)
              for (final status in nextValetStatuses(task.status))
                _action(
                    valetStatusLabel(status),
                    () => _run(() => _repository.advanceTask(task.id, status),
                        reload)),
            if (task.isMine && task.status == 'returning')
              _action('Aracı müşteriye teslim et',
                  () => _handover(task, false, reload)),
          ],
        ),
      ),
    );
  }

  Widget _action(String label, VoidCallback onPressed) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: FilledButton.tonal(
          onPressed: _busy ? null : onPressed,
          child: Text(label, textAlign: TextAlign.center),
        ),
      );
}
