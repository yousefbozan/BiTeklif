import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/errors/friendly_error.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/utils/formatters.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import 'package:king_auto/features/requests/data/service_request_model.dart';
import 'package:king_auto/features/requests/data/service_request_repository.dart';

class QuoteComparisonScreen extends StatefulWidget {
  const QuoteComparisonScreen({super.key, this.request, this.requestId});

  /// Used when the screen opens from a notification, without a loaded request.
  final String? requestId;
  final ServiceRequestModel? request;
  @override
  State<QuoteComparisonScreen> createState() => _QuoteComparisonState();
}

class _QuoteComparisonState extends State<QuoteComparisonScreen> {
  final _repository = ServiceRequestRepository();
  String _sort = 'Puan';
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final requestId = widget.request?.id ?? widget.requestId;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
          leading: IconButton(
              tooltip: 'Geri',
              onPressed: () => goBack(context, fallback: '/screen/21'),
              icon: const Icon(Icons.arrow_back_ios_new_rounded)),
          title: const Text('Teklifleri karşılaştır',
              style: TextStyle(fontWeight: FontWeight.w800))),
      body: requestId == null
          ? AppStateView(
              icon: Icons.receipt_long_outlined,
              title: 'Talep bilgisi bulunamadı.',
              description: 'Teklifleri görmek için taleplerinizden birini seçin.',
              actionLabel: 'Taleplerime Git',
              onAction: () => context.go('/screen/21'))
          : SessionGate(
              builder: (_) => widget.request != null
                  ? _offers(widget.request!)
                  : AsyncLoader<ServiceRequestModel?>(
                      load: () => _repository.fetchRequest(requestId),
                      builder: (_, request, __) => request == null
                          ? const AppStateView(
                              icon: Icons.lock_outline_rounded,
                              title: 'Talep bulunamadı',
                              description:
                                  'Bu talep silinmiş veya size ait olmayabilir.')
                          : _offers(request))),
    );
  }

  Widget _offers(ServiceRequestModel request) =>
      LiveStream<List<ServiceOfferModel>>(
        create: () => _repository.watchOffers(request.id),
        builder: (context, received) {
          final offers = [...received];
          offers.sort((a, b) => _sort == 'Fiyat'
              ? a.price.compareTo(b.price)
              : _sort == 'Süre'
                  ? a.durationMinutes.compareTo(b.durationMinutes)
                  : (b.mechanicRating ?? 0).compareTo(a.mechanicRating ?? 0));
          if (offers.isEmpty) {
            return const AppStateView(
                icon: Icons.hourglass_empty_rounded,
                title: 'Bu talep için henüz teklif gelmedi.',
                description:
                    'Talebi ilettiğiniz işletmeler teklif verdiğinde burada görünür.');
          }
          return ListView(padding: const EdgeInsets.all(20), children: [
            Wrap(
                spacing: 8,
                children: ['Puan', 'Fiyat', 'Süre']
                    .map((value) => ChoiceChip(
                        label: Text(value),
                        selected: _sort == value,
                        onSelected: (_) => setState(() => _sort = value)))
                    .toList()),
            const SizedBox(height: 14),
            for (final offer in offers)
              _OfferCard(
                  offer: offer,
                  onAccept: _busy ? null : () => _accept(request, offer),
                  onReject: _busy ? null : () => _reject(offer))
          ]);
        },
      );

  Future<bool> _confirm(String title, String body, String action) async =>
      await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                  title: Text(title),
                  content: Text(body),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Vazgeç')),
                    FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(action))
                  ])) ==
      true;

  Future<void> _accept(
      ServiceRequestModel request, ServiceOfferModel offer) async {
    if (!await _confirm(
        'Teklifi kabul et',
        '${offer.mechanicName} teklifini ${formatPrice(offer.price)} karşılığında kabul etmek istediğinize emin misiniz? Diğer teklifler kapanır.',
        'Kabul et')) {
      return;
    }
    await _run(() => _repository.acceptOffer(request, offer),
        'Teklif kabul edildi.', () => context.push('/service-tracking'));
  }

  Future<void> _reject(ServiceOfferModel offer) async {
    if (!await _confirm(
        'Teklifi reddet',
        '${offer.mechanicName} teklifini reddetmek istediğinize emin misiniz? Bu işlem geri alınamaz.',
        'Reddet')) {
      return;
    }
    await _run(() => _repository.rejectOffer(offer), 'Teklif reddedildi.');
  }

  Future<void> _run(Future<void> Function() action, String success,
      [VoidCallback? then]) async {
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      showMessage(context, success);
      then?.call();
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.onAccept,
    required this.onReject,
  });
  final ServiceOfferModel offer;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  @override
  Widget build(BuildContext context) {
    final open = offer.status == 'pending' || offer.status == 'offered';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(offer.mechanicName,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800))),
              if (offer.mechanicRating != null)
                Text(
                    '★ ${offer.mechanicRating!.toStringAsFixed(1)} (${offer.reviewCount ?? 0})')
            ]),
            if (offer.businessName != null &&
                offer.businessName != offer.mechanicName)
              Text(offer.businessName!,
                  style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            Text(formatPrice(offer.price),
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.blue)),
            const SizedBox(height: 6),
            if (offer.durationMinutes > 0)
              Text('Tahmini süre: ${formatDuration(offer.durationMinutes)}'),
            if (offer.validUntil != null)
              Text('Geçerlilik: ${formatDateTime(offer.validUntil!)}'),
            if (offer.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(offer.description),
            ],
            const SizedBox(height: 14),
            if (!open)
              Text(quoteStatusLabel(offer.status),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary))
            else
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: onReject, child: const Text('Reddet'))),
                const SizedBox(width: 8),
                Expanded(
                    child: FilledButton(
                        onPressed: onAccept, child: const Text('Kabul et')))
              ])
          ])));
  }
}

String quoteStatusLabel(String status) => switch (status) {
      'offered' || 'pending' => 'Yanıt bekliyor',
      'accepted' => 'Kabul edildi',
      'rejected' => 'Reddedildi',
      'withdrawn' => 'İşletme teklifi geri çekti',
      'expired' => 'Süresi doldu',
      _ => 'Kapandı',
    };
