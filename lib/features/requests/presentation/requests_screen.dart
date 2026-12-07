import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import '../data/service_request_model.dart';
import '../data/service_request_repository.dart';

class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
          title: const Text('Taleplerim',
              style: TextStyle(fontWeight: FontWeight.w800))),
      body: StreamBuilder<List<ServiceRequestModel>>(
          stream: ServiceRequestRepository().watchRequests(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                  child: Text('Talepler yüklenemedi: ${snapshot.error}'));
            }
            final requests = snapshot.data ?? const <ServiceRequestModel>[];
            if (requests.isEmpty) {
              return _Empty(onTap: () => context.push('/screen/09'));
            }
            return ListView(padding: const EdgeInsets.all(20), children: [
              for (final request in requests)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                        child: ListTile(
                            onTap: () =>
                                context.push('/screen/29', extra: request),
                            leading: const CircleAvatar(
                                backgroundColor: Color(0xFFEAF1FF),
                                child: Icon(Icons.build_outlined,
                                    color: AppColors.blue)),
                            title: Text(request.serviceCategory,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            subtitle: Text(_status(request.status)),
                            trailing: const Icon(Icons.chevron_right_rounded))))
            ]);
          }));
  static String _status(ServiceRequestStatus status) => switch (status) {
        ServiceRequestStatus.submitted => 'İşletmelerden teklif bekleniyor',
        ServiceRequestStatus.offersReceived => 'Teklifler hazır',
        ServiceRequestStatus.accepted => 'Teklif kabul edildi',
        ServiceRequestStatus.cancelled => 'İptal edildi',
        _ => 'İşlem devam ediyor'
      };
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.receipt_long_outlined,
                size: 52, color: AppColors.blue),
            const SizedBox(height: 14),
            const Text('Henüz servis talebiniz yok.',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 18),
            FilledButton(onPressed: onTap, child: const Text('Talep oluştur'))
          ])));
}
