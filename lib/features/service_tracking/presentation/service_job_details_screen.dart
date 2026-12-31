import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/errors/friendly_error.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/utils/formatters.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import 'package:king_auto/core/widgets/form_sheet.dart';

import '../data/service_job_model.dart';
import '../data/service_tracking_repository.dart';

class ServiceJobDetailsScreen extends StatefulWidget {
  const ServiceJobDetailsScreen({super.key, required this.jobId});

  final String jobId;

  @override
  State<ServiceJobDetailsScreen> createState() =>
      _ServiceJobDetailsScreenState();
}

class _ServiceJobDetailsScreenState extends State<ServiceJobDetailsScreen> {
  final _repository = ServiceTrackingRepository();
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, [String? success]) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && success != null) showMessage(context, success);
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context, fallback: '/service-tracking'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
        title: const Text('Onarım süreci',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Servisle mesajlaş',
            onPressed: _busy ? null : _openChat,
            icon: const Icon(Icons.chat_bubble_outline_rounded),
          ),
        ],
      ),
      body: SessionGate(
        builder: (_) => LiveStream<ServiceJobModel?>(
          create: () => _repository.watchJob(widget.jobId),
          builder: (context, job) => job == null
              ? const AppStateView(
                  icon: Icons.lock_outline_rounded,
                  title: 'Servis kaydı bulunamadı.',
                  description: 'Kayıt silinmiş veya size ait olmayabilir.')
              : LiveStream<List<ServiceJobApproval>>(
                  create: () => _repository.watchApprovals(widget.jobId),
                  builder: (context, approvals) =>
                      LiveStream<List<ServiceJobStatusEvent>>(
                    create: () => _repository.watchHistory(widget.jobId),
                    builder: (context, history) =>
                        _content(job, approvals, history),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _content(ServiceJobModel job, List<ServiceJobApproval> approvals,
      List<ServiceJobStatusEvent> history) {
    final isCustomer = job.customerId == _repository.userId;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      children: [
        _jobHeader(job),
        for (final approval in approvals) ...[
          const SizedBox(height: 12),
          _approvalCard(approval, isCustomer),
        ],
        const SizedBox(height: 16),
        if (isCustomer)
          ..._customerActions(job)
        else
          ..._businessActions(job, approvals),
        const SizedBox(height: 22),
        const Text('Servis aşamaları',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        if (history.isEmpty)
          const Text('Henüz durum geçmişi bulunmuyor.',
              style: TextStyle(color: AppColors.textSecondary)),
        for (var index = 0; index < history.length; index++)
          _TimelineItem(
              event: history[index], isLast: index == history.length - 1),
      ],
    );
  }

  Widget _jobHeader(ServiceJobModel job) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                (job.vehicleLabel ?? '').isEmpty
                    ? 'Araç bilgisi yok'
                    : job.vehicleLabel!,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(job.businessName ?? 'Servis işletmesi'),
            const SizedBox(height: 10),
            Text(serviceJobStatusLabel(job.status),
                style: const TextStyle(
                    color: AppColors.blue, fontWeight: FontWeight.w700)),
            if (job.acceptedPrice != null)
              Text('Kabul edilen teklif: ${formatPrice(job.acceptedPrice!)}'),
            if (job.estimatedDeliveryAt != null)
              Text('Tahmini teslim: ${formatDate(job.estimatedDeliveryAt!)}'),
          ],
        ),
      ),
    );
  }

  Widget _approvalCard(ServiceJobApproval approval, bool isCustomer) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Ek işlem • ${switch (approval.status) {
                  'approved' => 'Onaylandı',
                  'rejected' => 'Reddedildi',
                  _ => 'Müşteri onayı bekleniyor',
                }}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(approval.description),
            Text('Ek tutar: ${formatPrice(approval.additionalCost)}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            if (isCustomer && approval.isPending) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: _busy ? null : () => _decide(approval, false),
                        child: const Text('Reddet'))),
                const SizedBox(width: 8),
                Expanded(
                    child: FilledButton(
                        onPressed: _busy ? null : () => _decide(approval, true),
                        child: const Text('Onayla'))),
              ]),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _customerActions(ServiceJobModel job) => [
        if (job.status == 'ready_for_delivery')
          FilledButton(
            onPressed: _busy
                ? null
                : () => _run(() => _repository.confirmDelivery(job.id),
                    'Teslim bilgisi onaylandı.'),
            child: const Text('Aracımı teslim aldım'),
          ),
        if (job.status == 'delivered_to_customer' &&
            job.mechanicProfileId != null)
          FilledButton.icon(
            onPressed: () => context.push('/screen/31?job=${job.id}'),
            icon: const Icon(Icons.star_border_rounded),
            label: const Text('Servisi değerlendir'),
          ),
      ];

  List<Widget> _businessActions(
      ServiceJobModel job, List<ServiceJobApproval> approvals) {
    final latest = approvals.isEmpty ? null : approvals.first.status;
    return [
      if (job.status == 'approval_required' &&
          latest != 'pending' &&
          latest != 'approved')
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(
            onPressed: _busy ? null : () => _requestApproval(job),
            child: const Text('Ek işlem onayı iste'),
          ),
        ),
      for (final status in nextServiceJobStatuses(job.status, approval: latest))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FilledButton(
            onPressed: _busy ? null : () => _advance(job, status),
            child: Text('Aşamayı ilerlet: ${serviceJobStatusLabel(status)}',
                textAlign: TextAlign.center),
          ),
        ),
      if (job.status == 'ready_for_delivery')
        const Text('Müşterinin araç teslimini onaylaması bekleniyor.',
            style: TextStyle(color: AppColors.textSecondary)),
    ];
  }

  Future<void> _advance(ServiceJobModel job, String status) => showFormSheet(
        context,
        title: serviceJobStatusLabel(status),
        description: 'Müşteri bu güncellemeyi ve notunuzu görür.',
        fields: const [
          SheetField(
              key: 'note',
              label: 'Not (isteğe bağlı)',
              maxLines: 3,
              maxLength: 500),
        ],
        submitLabel: 'Durumu güncelle',
        onSubmit: (values) =>
            _repository.updateStatus(job.id, status, values['note']!),
      );

  Future<void> _requestApproval(ServiceJobModel job) => showFormSheet(
        context,
        title: 'Ek işlem onayı',
        fields: [
          const SheetField(
              key: 'description',
              label: 'Yapılacak ek işlem',
              maxLines: 3,
              maxLength: 500,
              validate: requiredText),
          SheetField(
              key: 'cost',
              label: 'Ek tutar (₺)',
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              validate: (value) =>
                  parsePrice(value) == null ? 'Geçerli bir tutar girin.' : null),
        ],
        submitLabel: 'Müşteriye gönder',
        onSubmit: (values) => _repository.requestApproval(
            jobId: job.id,
            description: values['description']!,
            additionalCost: parsePrice(values['cost']!)!),
      );

  Future<void> _decide(ServiceJobApproval approval, bool approve) => _run(
      () => _repository.decideApproval(approval.id, approve),
      approve ? 'Ek işlem onaylandı.' : 'Ek işlem reddedildi.');

  Future<void> _openChat() => _run(() async {
        final id = await _repository.openConversation(widget.jobId);
        if (mounted) context.push('/screen/38?id=$id');
      });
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
                      Text(serviceJobStatusLabel(event.status),
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      if (event.description.isNotEmpty &&
                          event.description != 'Customer confirmed delivery.')
                        Text(event.description),
                      const SizedBox(height: 6),
                      Text(formatDateTime(event.createdAt),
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
