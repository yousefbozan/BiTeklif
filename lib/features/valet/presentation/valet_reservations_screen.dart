import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/errors/friendly_error.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/utils/formatters.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import '../data/valet_model.dart';
import '../data/valet_repository.dart';

class ValetReservationsScreen extends StatefulWidget {
  const ValetReservationsScreen({super.key});

  @override
  State<ValetReservationsScreen> createState() =>
      _ValetReservationsScreenState();
}

class _ValetReservationsScreenState extends State<ValetReservationsScreen> {
  final _repository = ValetRepository();
  bool _busy = false;

  Future<void> _acknowledge(VehicleHandover handover) async {
    setState(() => _busy = true);
    try {
      await _repository.acknowledgeHandover(handover.id);
      if (mounted) showMessage(context, 'Teslim kaydı onaylandı.');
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
              onPressed: () => goBack(context),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20)),
          title: const Text('Vale rezervasyonlarım',
              style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
                tooltip: 'Yeni vale talebi',
                onPressed: () => context.push('/screen/11'),
                icon: const Icon(Icons.add_rounded))
          ]),
      body: SessionGate(
        description: 'Vale rezervasyonlarınızı görmek için giriş yapın.',
        builder: (_) => LiveStream<List<ValetReservation>>(
          create: _repository.watchReservations,
          builder: (context, reservations) {
            if (reservations.isEmpty) {
              return AppStateView(
                  icon: Icons.local_taxi_outlined,
                  title: 'Vale rezervasyonunuz yok',
                  description:
                      'Aracınızı servise veya muayeneye sizin yerinize götürelim.',
                  actionLabel: 'Vale talebi oluştur',
                  onAction: () => context.push('/screen/11'));
            }
            return LiveStream<List<VehicleHandover>>(
              create: _repository.watchHandovers,
              builder: (context, handovers) => ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: reservations.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) => _reservation(
                    reservations[index],
                    handovers
                        .where((item) =>
                            item.requestId == reservations[index].id)
                        .toList()),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _reservation(
      ValetReservation reservation, List<VehicleHandover> handovers) {
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(reservation.serviceAddress,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Alınacak adres: ${reservation.pickupAddress}'),
              if (reservation.scheduledAt != null)
                Text('Alınma: ${formatDateTime(reservation.scheduledAt!)}'),
              const SizedBox(height: 8),
              Text(valetStatusLabel(reservation.rawStatus ?? ''),
                  style: const TextStyle(
                      color: AppColors.blue, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(reservation.fee == 0
                  ? 'Ücret: henüz belirlenmedi'
                  : 'Ücret: ${formatPrice(reservation.fee)}'),
              for (final handover in handovers) _handover(handover),
            ])));
  }

  Widget _handover(VehicleHandover handover) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                handover.isPickup ? 'Teslim alma kaydı' : 'Geri teslim kaydı',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            Text([
              if (handover.createdAt != null)
                formatDateTime(handover.createdAt!),
              if (handover.mileage != null) '${handover.mileage} km',
              if (handover.fuelLevel != null) 'Yakıt: ${handover.fuelLevel}',
              if (handover.staffName != null) handover.staffName!,
            ].join(' • ')),
            if (handover.damageNotes != null)
              Text('Hasar notu: ${handover.damageNotes}'),
            if (handover.customerConfirmed)
              const Text('Tarafınızdan onaylandı',
                  style: TextStyle(
                      color: AppColors.success, fontWeight: FontWeight.w700))
            else
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _acknowledge(handover),
                  child: Text(handover.isPickup
                      ? 'Teslim bilgilerini onayla'
                      : 'Aracımı teslim aldım'),
                ),
              ),
          ],
        ),
      );
}
