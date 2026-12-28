import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/utils/formatters.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import 'package:king_auto/features/king_ai/presentation/king_ai_fab.dart';
import '../data/service_request_model.dart';
import '../data/service_request_repository.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  final _repository = ServiceRequestRepository();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Geri',
            onPressed: () => goBack(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          ),
          title: const Text('Taleplerim',
              style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
              tooltip: 'Yeni Talep',
              onPressed: () => context.push('/screen/09'),
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
            IconButton(
              tooltip: 'İş Takibi',
              onPressed: () => context.push('/service-tracking'),
              icon: const Icon(Icons.track_changes_outlined),
            ),
          ],
        ),
        floatingActionButton: const KingAiFab(),
        body: SessionGate(
          description: 'Servis taleplerinizi görmek için giriş yapın.',
          builder: (_) => LiveStream<List<ServiceRequestModel>>(
            create: _repository.watchRequests,
            builder: (context, requests) {
              if (requests.isEmpty) {
                return AppStateView(
                  icon: Icons.receipt_long_outlined,
                  title: 'Henüz servis talebiniz yok.',
                  description:
                      'Talep oluşturun, seçtiğiniz işletmeler size teklif göndersin.',
                  actionLabel: 'Talep oluştur',
                  onAction: () => context.push('/screen/09'),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                    20, 20, 20, KingAiFab.listBottomPadding),
                itemCount: requests.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) =>
                    _RequestTile(request: requests[index]),
              );
            },
          ),
        ),
      );
}

class _RequestTile extends StatelessWidget {
  const _RequestTile({required this.request});

  final ServiceRequestModel request;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: () => switch (request.status) {
          ServiceRequestStatus.draft =>
            context.push('/screen/09', extra: request),
          ServiceRequestStatus.accepted ||
          ServiceRequestStatus.closed =>
            context.push('/service-tracking'),
          _ => context.push('/screen/29?id=${request.id}', extra: request),
        },
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFEAF1FF),
          child: Icon(Icons.build_outlined, color: AppColors.blue),
        ),
        title: Text(request.serviceCategory,
            style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text([
          requestStatusLabel(request.status),
          if (request.createdAt != null) formatDate(request.createdAt!),
        ].join(' • ')),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
