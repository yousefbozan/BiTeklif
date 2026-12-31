import 'package:flutter/material.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/form_sheet.dart';
import '../../mechanics/data/mechanic_repository.dart';
import '../../requests/data/service_request_model.dart';
import '../../requests/data/service_request_repository.dart';
import '../data/business_quote_repository.dart';
import 'quote_comparison_screen.dart';

/// Requests sent to one business, with a form to answer them with a quote.
class BusinessRequestsScreen extends StatefulWidget {
  const BusinessRequestsScreen({super.key, required this.businessId});

  final String businessId;

  @override
  State<BusinessRequestsScreen> createState() => _BusinessRequestsScreenState();
}

class _BusinessRequestsScreenState extends State<BusinessRequestsScreen> {
  final _repository = BusinessQuoteRepository();
  bool _busy = false;

  /// A quote names the mechanic who will do the work.
  Future<String?> _pickMechanic() async {
    final own = await _repository.fetchOwnMechanicId();
    final mechanics = (await MechanicRepository().fetchMechanics())
        .where((item) => item.businessId == widget.businessId)
        .toList();
    if (own != null && mechanics.any((item) => item.id == own)) return own;
    if (mechanics.isEmpty) {
      throw StateError(
          'Teklif verebilmek için işletmenizde onaylı en az bir usta olmalı.');
    }
    if (mechanics.length == 1 || !mounted) return mechanics.first.id;
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text('İşi yapacak usta',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
            for (final item in mechanics)
              ListTile(
                title: Text(item.name),
                onTap: () => Navigator.pop(sheetContext, item.id),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _quote(BusinessServiceRequest request,
      Future<void> Function() reload) async {
    String? mechanicId;
    setState(() => _busy = true);
    try {
      mechanicId = await _pickMechanic();
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mechanicId == null || !mounted) return;
    String? positive(String value, int max) {
      final number = int.tryParse(value.trim());
      return number == null || number < 1 || number > max
          ? '1 ile $max arasında bir sayı girin.'
          : null;
    }

    final sent = await showFormSheet(
      context,
      title: 'Teklif ver',
      description: '${request.vehicleLabel} • ${request.category}',
      fields: [
        SheetField(
          key: 'amount',
          label: 'Tutar (₺)',
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          validate: (value) => (parsePrice(value) ?? 0) <= 0
              ? 'Geçerli bir tutar girin.'
              : null,
        ),
        SheetField(
          key: 'hours',
          label: 'Tahmini süre (saat)',
          keyboard: TextInputType.number,
          validate: (value) => positive(value, 720),
        ),
        SheetField(
          key: 'days',
          label: 'Teklif geçerliliği (gün)',
          keyboard: TextInputType.number,
          validate: (value) => positive(value, 90),
        ),
        const SheetField(
          key: 'description',
          label: 'Yapılacak işlemler',
          maxLines: 4,
          maxLength: 1000,
          validate: requiredText,
        ),
      ],
      submitLabel: 'Teklifi gönder',
      onSubmit: (values) => _repository.sendQuote(
        requestId: request.id,
        businessId: widget.businessId,
        mechanicId: mechanicId!,
        amount: parsePrice(values['amount']!)!,
        durationMinutes: int.parse(values['hours']!) * 60,
        validDays: int.parse(values['days']!),
        description: values['description']!,
      ),
    );
    if (sent && mounted) {
      showMessage(context, 'Teklifiniz müşteriye iletildi.');
      await reload();
    }
  }

  void _photos(BusinessServiceRequest request) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => SizedBox(
        height: 420,
        child: AsyncLoader<List<String>>(
          load: () => ServiceRequestRepository().fetchPhotoUrls(request.id),
          builder: (_, urls, __) => urls.isEmpty
              ? const AppStateView(
                  icon: Icons.image_not_supported_outlined,
                  title: 'Fotoğraf eklenmemiş')
              : ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final url in urls)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Image.network(
                          url,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Center(
                              child: Text('Fotoğraf açılamadı')),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context, fallback: '/screen/32'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Gelen talepler',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SessionGate(
        builder: (_) => AsyncLoader<List<BusinessServiceRequest>>(
          load: () => _repository.fetchRequests(widget.businessId),
          builder: (context, requests, reload) {
            if (requests.isEmpty) {
              return const AppStateView(
                icon: Icons.inbox_outlined,
                title: 'Gelen talep yok',
                description:
                    'Müşteriler işletmenizi seçtiğinde talepler burada listelenir.',
              );
            }
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              itemCount: requests.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) => _request(requests[index], reload),
            );
          },
        ),
      ),
    );
  }

  Widget _request(
      BusinessServiceRequest request, Future<void> Function() reload) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${request.vehicleLabel} • ${request.category}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(request.description),
            const SizedBox(height: 6),
            Text(
              [
                if (request.vehicleMileage != null)
                  '${request.vehicleMileage} km',
                if (request.preferredAt != null)
                  'Tercih: ${formatDateTime(request.preferredAt!)}',
                request.deliveryPreference == 'valet'
                    ? 'Vale ile teslim'
                    : 'Müşteri getirecek',
              ].join(' • '),
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            Text(
              request.quoteStatus == null
                  ? requestStatusLabel(
                      ServiceRequestModel.statusFromSupabase(request.status))
                  : 'Teklifiniz: ${formatPrice(request.quoteAmount ?? 0)} • ${quoteStatusLabel(request.quoteStatus!)}',
              style: const TextStyle(
                  color: AppColors.blue, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: () => _photos(request),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Fotoğraflar'),
                ),
                if (request.canQuote)
                  FilledButton(
                    onPressed: _busy ? null : () => _quote(request, reload),
                    child: const Text('Teklif ver'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
