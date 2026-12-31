import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../vehicle/data/vehicle_model.dart';
import '../../vehicle/data/vehicle_repository.dart';
import '../data/towing_repository.dart';

/// Customer side: towing requests with their live offers.
class TowingRequestsScreen extends StatefulWidget {
  const TowingRequestsScreen({super.key});

  @override
  State<TowingRequestsScreen> createState() => _TowingRequestsScreenState();
}

class _TowingRequestsScreenState extends State<TowingRequestsScreen> {
  final _repository = TowingRepository();
  bool _busy = false;

  Future<void> _create() async {
    final created = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => TowingRequestForm(repository: _repository)));
    if (created == true && mounted) {
      showMessage(context, 'Çekici talebiniz iletildi.');
    }
  }

  Future<void> _accept(TowingOffer offer) async {
    setState(() => _busy = true);
    try {
      await _repository.acceptOffer(offer.id);
      if (mounted) showMessage(context, 'Çekici teklifi kabul edildi.');
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Çekici taleplerim',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Yeni çekici talebi',
            onPressed: _create,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: SessionGate(
        description: 'Çekici çağırmak için giriş yapın.',
        builder: (_) => LiveStream<List<TowingRequest>>(
          create: _repository.watchRequests,
          builder: (context, requests) {
            if (requests.isEmpty) {
              return AppStateView(
                icon: Icons.local_shipping_outlined,
                title: 'Çekici talebiniz yok',
                description:
                    'Talep oluşturun, çekici işletmeleri fiyat ve varış süresi göndersin.',
                actionLabel: 'Çekici çağır',
                onAction: _create,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: requests.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) => _request(requests[index]),
            );
          },
        ),
      ),
    );
  }

  Widget _request(TowingRequest request) {
    return Card(
      key: ValueKey(request.id),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${request.currentAddress} → ${request.targetAddress}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            if (request.createdAt != null)
              Text(formatDateTime(request.createdAt!),
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            Text(towingStatusLabel(request.status),
                style: const TextStyle(
                    color: AppColors.blue, fontWeight: FontWeight.w700)),
            if (request.status != 'created' && request.status != 'cancelled')
              _TowingOffers(
                repository: _repository,
                requestId: request.id,
                onAccept: _busy ? null : _accept,
              ),
          ],
        ),
      ),
    );
  }
}

/// Offers of one request; keeps its own subscription while the card is shown.
class _TowingOffers extends StatelessWidget {
  const _TowingOffers({
    required this.repository,
    required this.requestId,
    required this.onAccept,
  });

  final TowingRepository repository;
  final String requestId;
  final ValueChanged<TowingOffer>? onAccept;

  @override
  Widget build(BuildContext context) => LiveStream<List<TowingOffer>>(
        create: () => repository.watchOffers(requestId),
        builder: (_, offers) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final offer in offers)
              if (offer.status == 'pending' || offer.status == 'accepted')
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(offer.providerName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text(
                                '${formatPrice(offer.price)} • yaklaşık ${formatDuration(offer.etaMinutes)}'),
                            if (offer.providerPhone != null)
                              Text('Telefon: ${offer.providerPhone}'),
                          ],
                        ),
                      ),
                      if (offer.status == 'pending')
                        FilledButton(
                          onPressed: onAccept == null
                              ? null
                              : () => onAccept!(offer),
                          child: const Text('Kabul et'),
                        ),
                    ],
                  ),
                ),
          ],
        ),
      );
}

class TowingRequestForm extends StatefulWidget {
  const TowingRequestForm({super.key, required this.repository});

  final TowingRepository repository;

  @override
  State<TowingRequestForm> createState() => _TowingRequestFormState();
}

class _TowingRequestFormState extends State<TowingRequestForm> {
  static const _reasons = [
    'Arıza',
    'Kaza',
    'Lastik patlaması',
    'Akü bitti',
    'Yakıt bitti',
    'Araç taşıma',
    'Diğer',
  ];

  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _target = TextEditingController();
  final _description = TextEditingController();
  String _reason = _reasons.first;
  VehicleModel? _vehicle;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _target.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Bu alan zorunludur.' : null;

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.createRequest(
        vehicleId: _vehicle!.id,
        currentAddress: _current.text,
        targetAddress: _target.text,
        reason: _reason,
        description: _description.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = friendlyError(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Çekici çağır',
              style: TextStyle(fontWeight: FontWeight.w800))),
      body: AsyncLoader<List<VehicleModel>>(
        load: VehicleRepository().fetchVehicles,
        builder: (context, vehicles, reload) {
          if (vehicles.isEmpty) {
            return AppStateView(
              icon: Icons.directions_car_outlined,
              title: 'Önce bir araç ekleyin',
              description: 'Çekici talebi için kayıtlı araç gerekir.',
              actionLabel: 'Araç ekle',
              onAction: () async {
                await context.push('/screen/06');
                await reload();
              },
            );
          }
          final selected = _vehicle?.id;
          _vehicle = vehicles.firstWhere((item) => item.id == selected,
              orElse: () => vehicles.first);
          return Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                    'Acil tehlike varsa önce 112’yi arayın ve güvenli bir yerde bekleyin.',
                    style: TextStyle(color: Color(0xFF92400E))),
                const SizedBox(height: 14),
                DropdownButtonFormField<VehicleModel>(
                  value: _vehicle,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Araç'),
                  items: [
                    for (final item in vehicles)
                      DropdownMenuItem(
                          value: item,
                          child: Text(
                              '${item.title} • ${item.plateLabel}',
                              overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (value) => setState(() => _vehicle = value),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _reason,
                  decoration: const InputDecoration(labelText: 'Neden'),
                  items: [
                    for (final item in _reasons)
                      DropdownMenuItem(value: item, child: Text(item)),
                  ],
                  onChanged: (value) =>
                      setState(() => _reason = value ?? _reason),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _current,
                  validator: _required,
                  decoration: const InputDecoration(
                      labelText: 'Aracın bulunduğu adres'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _target,
                  validator: _required,
                  decoration:
                      const InputDecoration(labelText: 'Götürüleceği adres'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: const InputDecoration(
                      labelText: 'Açıklama (isteğe bağlı)',
                      alignLabelWithHint: true),
                ),
                if (_error != null)
                  Text(_error!,
                      style: const TextStyle(color: Color(0xFFDC2626))),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: Text(_saving ? 'Gönderiliyor…' : 'Teklif iste'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
