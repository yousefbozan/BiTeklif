import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import '../data/valet_model.dart';
import '../data/valet_repository.dart';

class ValetReservationsScreen extends StatelessWidget {
  const ValetReservationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
          title: const Text('Vale rezervasyonlarım',
              style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
                onPressed: () => context.push('/screen/11'),
                icon: const Icon(Icons.add_rounded))
          ]),
      body: StreamBuilder<List<ValetReservation>>(
        stream: ValetRepository().watchReservations(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Rezervasyonlar yüklenemedi: ${snapshot.error}'));
          }
          final reservations = snapshot.data ?? const <ValetReservation>[];
          if (reservations.isEmpty) {
            return Center(
                child: FilledButton(
                    onPressed: () => context.push('/screen/11'),
                    child: const Text('Vale talebi oluştur')));
          }
          return ListView(padding: const EdgeInsets.all(20), children: [
            for (final reservation in reservations)
              _ReservationCard(reservation: reservation)
          ]);
        },
      ),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({required this.reservation});
  final ValetReservation reservation;
  @override
  Widget build(BuildContext context) {
    return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(reservation.serviceAddress,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Alınacak adres: ${reservation.pickupAddress}'),
              const SizedBox(height: 8),
              Text(_status(reservation.status),
                  style: const TextStyle(
                      color: AppColors.blue, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(reservation.fee == 0
                  ? 'Ücret: fiyatlandırma bekleniyor'
                  : 'Ücret: ${reservation.fee.toStringAsFixed(0)} TL'),
              if (reservation.status == ValetStatus.arrived)
                OutlinedButton(
                    onPressed: () => _pickupDialog(context),
                    child: const Text('Araç teslimini doğrula')),
              if (reservation.status == ValetStatus.reachedCustomer)
                OutlinedButton(
                    onPressed: () => _returnDialog(context),
                    child: const Text('Geri teslimi doğrula'))
            ])));
  }

  static String _status(ValetStatus status) => switch (status) {
        ValetStatus.awaitingAssignment => 'Vale bekleniyor',
        ValetStatus.assigned => 'Vale görevlisi atandı',
        ValetStatus.onTheWay => 'Vale yola çıktı',
        ValetStatus.arrived => 'Vale adrese ulaştı',
        ValetStatus.pickedUp => 'Araç teslim alındı',
        ValetStatus.goingToService => 'Araç servise götürülüyor',
        ValetStatus.deliveredToService => 'Araç servise teslim edildi',
        ValetStatus.serviceCompleted => 'Servis işlemi tamamlandı',
        ValetStatus.awaitingReturn => 'Geri teslim için vale bekleniyor',
        ValetStatus.returning => 'Araç kullanıcıya getiriliyor',
        ValetStatus.reachedCustomer => 'Kullanıcıya ulaşıldı',
        ValetStatus.returned => 'Araç teslim edildi'
      };
  Future<void> _pickupDialog(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<int>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Araç teslim alma'),
                content: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Kilometre')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Vazgeç')),
                  FilledButton(
                      onPressed: () =>
                          Navigator.pop(context, int.tryParse(controller.text)),
                      child: const Text('Onayla'))
                ]));
    controller.dispose();
    if (result == null || !context.mounted) return;
    try {
      await ValetRepository()
          .confirmPickup(reservation.id, mileage: result, keyHandedOver: true);
    } catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _returnDialog(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<int>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Geri teslim'),
                content: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Teslim kilometresi')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Vazgeç')),
                  FilledButton(
                      onPressed: () =>
                          Navigator.pop(context, int.tryParse(controller.text)),
                      child: const Text('Onayla'))
                ]));
    controller.dispose();
    if (result == null || !context.mounted) return;
    try {
      await ValetRepository().confirmReturn(reservation.id, mileage: result);
    } catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}
