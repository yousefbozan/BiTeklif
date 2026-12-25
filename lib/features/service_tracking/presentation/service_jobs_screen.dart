import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import '../data/service_job_model.dart';
import '../data/service_tracking_repository.dart';

class ServiceJobsScreen extends StatelessWidget {
  const ServiceJobsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
          title: const Text('Servis takibi',
              style: TextStyle(fontWeight: FontWeight.w800))),
      body: StreamBuilder<List<ServiceJobModel>>(
        stream: ServiceTrackingRepository().watchJobs(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _Message(message: snapshot.error.toString());
          }
          final jobs = snapshot.data ?? const <ServiceJobModel>[];
          if (jobs.isEmpty) {
            return const _Message(message: 'Aktif servis kaydınız bulunmuyor.');
          }
          return ListView(padding: const EdgeInsets.all(20), children: [
            for (final job in jobs)
              Card(
                  child: ListTile(
                      onTap: () => context.push('/service-tracking/${job.id}'),
                      leading: const Icon(Icons.build_circle_outlined,
                          color: AppColors.blue),
                      title: Text(job.businessName ?? 'Servis kaydı',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(job.status.replaceAll('_', ' ')),
                      trailing: const Icon(Icons.chevron_right_rounded)))
          ]);
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary))));
}
