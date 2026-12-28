import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/supabase/supabase_config.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import '../data/service_job_model.dart';
import '../data/service_tracking_repository.dart';

class ServiceJobsScreen extends StatefulWidget {
  const ServiceJobsScreen(
      {super.key, this.isOffline = false, this.businessId});

  final bool isOffline;

  /// Shows the work orders of this business instead of the caller's own jobs.
  final String? businessId;

  @override
  State<ServiceJobsScreen> createState() => _ServiceJobsScreenState();
}

class _ServiceJobsScreenState extends State<ServiceJobsScreen> {
  final _repository = ServiceTrackingRepository();

  @override
  Widget build(BuildContext context) {
    final business = widget.businessId;
    final hasSession = SupabaseConfig.client?.auth.currentUser != null;
    void openRequests() => context.push('/screen/21');
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
          leading: IconButton(
              tooltip: 'Geri',
              onPressed: () => goBack(context),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20)),
          title: Text(business == null ? 'Servis takibi' : 'İş emirleri',
              style: const TextStyle(fontWeight: FontWeight.w800))),
      body: widget.isOffline
          ? const AppStateView(
              icon: Icons.wifi_off_rounded,
              title: 'Bağlantı yok',
              description:
                  'Çevrimdışı moddasınız. Bağlantı sağlanınca yenileyin.')
          : !hasSession
              ? AppStateView(
                  icon: Icons.person_outline_rounded,
                  title: 'Oturum açılmadı',
                  description:
                      'Aktif servis kaydı için oturum açın veya taleplerinizi inceleyin.',
                  actionLabel: 'Taleplerime Git',
                  onAction: openRequests)
              : LiveStream<List<ServiceJobModel>>(
                  create: () => _repository.watchJobs(businessId: business),
                  builder: (context, jobs) {
                    if (jobs.isEmpty) {
                      return business == null
                          ? AppStateView(
                              icon: Icons.build_circle_outlined,
                              title: 'Servis kaydınız bulunmuyor',
                              description:
                                  'Bir teklifi kabul ettiğinizde onarım süreci burada izlenir.',
                              actionLabel: 'Taleplerime Git',
                              onAction: openRequests)
                          : const AppStateView(
                              icon: Icons.build_circle_outlined,
                              title: 'Henüz iş emri yok',
                              description:
                                  'Müşteri teklifinizi kabul ettiğinde iş emri burada açılır.');
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: jobs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _JobTile(
                          job: jobs[index], forBusiness: business != null),
                    );
                  },
                ),
    );
  }
}

class _JobTile extends StatelessWidget {
  const _JobTile({required this.job, required this.forBusiness});

  final ServiceJobModel job;
  final bool forBusiness;

  @override
  Widget build(BuildContext context) {
    final title = forBusiness ? job.vehicleLabel : job.businessName;
    return Card(
        child: ListTile(
            onTap: () => context.push('/service-tracking/${job.id}'),
            leading: const Icon(Icons.build_circle_outlined,
                color: AppColors.blue),
            title: Text((title ?? '').isEmpty ? 'Servis kaydı' : title!,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(serviceJobStatusLabel(job.status)),
            trailing: const Icon(Icons.chevron_right_rounded)));
  }
}
