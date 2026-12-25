import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';

import '../data/service_job_model.dart';
import '../data/service_tracking_repository.dart';

class ServiceJobDetailsScreen extends StatelessWidget {
  const ServiceJobDetailsScreen({super.key, required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context) {
    final repository = ServiceTrackingRepository();
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
        title: const Text('Onarım süreci',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: StreamBuilder<ServiceJobModel?>(
        stream: repository.watchJob(jobId),
        builder: (context, jobSnapshot) {
          if (jobSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (jobSnapshot.hasError) {
            return Center(child: Text(jobSnapshot.error.toString()));
          }
          final job = jobSnapshot.data;
          if (job == null) {
            return const Center(child: Text('Servis kaydı bulunamadı.'));
          }
          return StreamBuilder<List<ServiceJobStatusEvent>>(
            stream: repository.watchHistory(jobId),
            builder: (context, historySnapshot) {
              if (historySnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final history =
                  historySnapshot.data ?? const <ServiceJobStatusEvent>[];
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                children: [
                  _jobHeader(job),
                  const SizedBox(height: 22),
                  const Text('Servis aşamaları',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  if (history.isEmpty)
                    const Text('Henüz durum geçmişi bulunmuyor.',
                        style: TextStyle(color: AppColors.textSecondary)),
                  for (var index = 0; index < history.length; index++)
                    _TimelineItem(
                        event: history[index],
                        isLast: index == history.length - 1),
                  if (job.status == 'ready_for_delivery')
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: FilledButton(
                        onPressed: () => _confirm(context, repository),
                        child: const Text('Araç teslimini doğrula'),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _jobHeader(ServiceJobModel job) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(job.vehicleLabel ?? 'Araç bilgisi',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(job.businessName ?? 'Servis işletmesi'),
            const SizedBox(height: 10),
            Text('Güncel durum: ${job.status.replaceAll('_', ' ')}',
                style: const TextStyle(
                    color: AppColors.blue, fontWeight: FontWeight.w700)),
            if (job.estimatedDeliveryAt != null)
              Text(
                  'Tahmini teslim: ${job.estimatedDeliveryAt!.day}.${job.estimatedDeliveryAt!.month}.${job.estimatedDeliveryAt!.year}'),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm(
      BuildContext context, ServiceTrackingRepository repository) async {
    try {
      await repository.confirmDelivery(jobId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Teslim bilgisi onaylandı.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({required this.event, required this.isLast});

  final ServiceJobStatusEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                  width: 14,
                  height: 14,
                  decoration: const BoxDecoration(
                      color: AppColors.blue, shape: BoxShape.circle)),
              if (!isLast)
                Expanded(child: Container(width: 2, color: AppColors.blue)),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(event.status.replaceAll('_', ' '),
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      if (event.description.isNotEmpty) Text(event.description),
                      const SizedBox(height: 6),
                      Text(
                          '${event.createdAt.day}.${event.createdAt.month}.${event.createdAt.year} ${event.createdAt.hour.toString().padLeft(2, '0')}:${event.createdAt.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12)),
                      if (event.actorName != null)
                        Text(event.actorName!,
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
