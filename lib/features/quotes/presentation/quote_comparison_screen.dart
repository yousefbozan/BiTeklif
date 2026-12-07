import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/features/requests/data/service_request_model.dart';
import 'package:king_auto/features/requests/data/service_request_repository.dart';

class QuoteComparisonScreen extends StatefulWidget {
  const QuoteComparisonScreen({super.key, this.request});
  final ServiceRequestModel? request;
  @override
  State<QuoteComparisonScreen> createState() => _QuoteComparisonState();
}

class _QuoteComparisonState extends State<QuoteComparisonScreen> {
  final _repository = ServiceRequestRepository();
  String _sort = 'Puan';

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    if (request == null) {
      return const Scaffold(
          body: Center(child: Text('Talep bilgisi bulunamadı.')));
    }
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
          leading: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded)),
          title: const Text('Teklifleri karşılaştır',
              style: TextStyle(fontWeight: FontWeight.w800))),
      body: StreamBuilder<List<ServiceOfferModel>>(
        stream: _repository.watchOffers(request.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Teklifler yüklenemedi: ${snapshot.error}'));
          }
          final offers = [...(snapshot.data ?? const <ServiceOfferModel>[])];
          offers.sort((a, b) => _sort == 'Fiyat'
              ? a.price.compareTo(b.price)
              : _sort == 'Süre'
                  ? a.durationMinutes.compareTo(b.durationMinutes)
                  : (b.mechanicRating ?? 0).compareTo(a.mechanicRating ?? 0));
          if (offers.isEmpty) {
            return const Center(
                child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Bu talep için henüz teklif gelmedi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700))));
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
                  onAccept: () => _accept(request, offer),
                  onReject: () => _reject(offer))
          ]);
        },
      ),
    );
  }

  Future<void> _accept(
      ServiceRequestModel request, ServiceOfferModel offer) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Teklifi kabul et'),
                content: Text(
                    '${offer.mechanicName} teklifini kabul etmek istediğinize emin misiniz?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Vazgeç')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Kabul et'))
                ]));
    if (confirmed != true) return;
    try {
      await _repository.acceptOffer(request, offer);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Teklif kabul edildi.')));
        context.push('/service-tracking');
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _reject(ServiceOfferModel offer) async {
    try {
      await _repository.rejectOffer(offer);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard(
      {required this.offer, required this.onAccept, required this.onReject});
  final ServiceOfferModel offer;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  @override
  Widget build(BuildContext context) => Card(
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
                Text('★ ${offer.mechanicRating!.toStringAsFixed(1)}')
            ]),
            const SizedBox(height: 12),
            Text('${offer.price.toStringAsFixed(0)} TL',
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.blue)),
            const SizedBox(height: 6),
            Text('Tahmini süre: ${offer.durationMinutes} dakika'),
            const SizedBox(height: 8),
            Text(offer.description),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                  child: OutlinedButton(
                      onPressed: onReject, child: const Text('Reddet'))),
              const SizedBox(width: 8),
              Expanded(
                  child: FilledButton(
                      onPressed: offer.status == 'pending' ? onAccept : null,
                      child: const Text('Kabul et')))
            ])
          ])));
}
