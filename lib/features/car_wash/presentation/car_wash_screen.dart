import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../vehicle/data/vehicle_model.dart';
import '../../vehicle/data/vehicle_repository.dart';
import '../data/car_wash_repository.dart';

typedef _CarWashData = ({
  List<CarWashBusiness> businesses,
  List<CarWashReservation> reservations,
  List<VehicleModel> vehicles,
});

class CarWashScreen extends StatefulWidget {
  const CarWashScreen({super.key});

  @override
  State<CarWashScreen> createState() => _CarWashScreenState();
}

class _CarWashScreenState extends State<CarWashScreen> {
  final _repository = CarWashRepository();
  bool _busy = false;

  Future<_CarWashData> _load() async {
    final results = await Future.wait([
      _repository.fetchBusinesses(),
      _repository.fetchReservations(),
      VehicleRepository().fetchVehicles(),
    ]);
    return (
      businesses: results[0] as List<CarWashBusiness>,
      reservations: results[1] as List<CarWashReservation>,
      vehicles: results[2] as List<VehicleModel>,
    );
  }

  Future<void> _reserve(CarWashService service, List<VehicleModel> vehicles,
      Future<void> Function() reload) async {
    if (vehicles.isEmpty) {
      await context.push('/screen/06');
      await reload();
      return;
    }
    final vehicle = vehicles.length == 1
        ? vehicles.first
        : await showModalBottomSheet<VehicleModel>(
            context: context,
            showDragHandle: true,
            builder: (sheetContext) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final item in vehicles)
                    ListTile(
                      title: Text(item.title),
                      subtitle: Text(item.plateLabel),
                      onTap: () => Navigator.pop(sheetContext, item),
                    ),
                ],
              ),
            ),
          );
    if (vehicle == null || !mounted) return;
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
      initialDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (now.hour + 1) % 24, minute: 0),
    );
    if (time == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await _repository.reserve(
        serviceId: service.id,
        vehicleId: vehicle.id,
        startsAt: DateTime(
            date.year, date.month, date.day, time.hour, time.minute),
      );
      if (mounted) showMessage(context, 'Rezervasyon talebiniz iletildi.');
      await reload();
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const heading = TextStyle(fontSize: 17, fontWeight: FontWeight.w800);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Oto yıkama',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SessionGate(
        description: 'Yıkama rezervasyonu için giriş yapın.',
        builder: (_) => AsyncLoader<_CarWashData>(
          load: _load,
          builder: (context, data, reload) {
            if (data.businesses.isEmpty && data.reservations.isEmpty) {
              return const AppStateView(
                icon: Icons.local_car_wash_outlined,
                title: 'Henüz oto yıkama işletmesi yok',
                description:
                    'Rezervasyon kabul eden işletmeler burada listelenecek.',
              );
            }
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                for (final business in data.businesses) ...[
                  Text(business.name, style: heading),
                  if (business.address != null)
                    Text(business.address!,
                        style:
                            const TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  for (final service in business.services)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(service.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text([
                          '${formatPrice(service.price)} • ${formatDuration(service.durationMinutes)}',
                          if ((service.description ?? '').isNotEmpty)
                            service.description!,
                        ].join('\n')),
                        trailing: TextButton(
                          onPressed: _busy
                              ? null
                              : () => _reserve(service, data.vehicles, reload),
                          child: const Text('Rezerve et'),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                ],
                if (data.reservations.isNotEmpty) ...[
                  const Text('Rezervasyonlarım', style: heading),
                  const SizedBox(height: 8),
                  for (final item in data.reservations)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text('${item.businessName} • ${item.serviceName}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text([
                          if (item.startsAt != null)
                            formatDateTime(item.startsAt!),
                          formatPrice(item.price),
                          carWashStatusLabel(item.status),
                        ].join(' • ')),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
