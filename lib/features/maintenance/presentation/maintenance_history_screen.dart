import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../vehicle/data/maintenance_record.dart';
import '../../vehicle/data/maintenance_repository.dart';
import '../../vehicle/data/vehicle_model.dart';
import '../../vehicle/data/vehicle_repository.dart';
import 'maintenance_record_form.dart';

class MaintenanceHistoryScreen extends StatefulWidget {
  const MaintenanceHistoryScreen({super.key, this.vehicleId});

  final String? vehicleId;

  @override
  State<MaintenanceHistoryScreen> createState() =>
      _MaintenanceHistoryScreenState();
}

class _MaintenanceHistoryScreenState extends State<MaintenanceHistoryScreen> {
  late String? _vehicleId = widget.vehicleId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context, fallback: '/screen/26'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Bakım geçmişi',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SessionGate(
        description: 'Bakım kayıtlarınızı görmek için giriş yapın.',
        builder: (_) => AsyncLoader<List<VehicleModel>>(
          load: VehicleRepository().fetchVehicles,
          builder: (context, vehicles, reload) {
            if (vehicles.isEmpty) {
              return AppStateView(
                icon: Icons.directions_car_outlined,
                title: 'Henüz aracınız yok',
                description: 'Bakım kaydı tutmak için önce araç ekleyin.',
                actionLabel: 'Araç ekle',
                onAction: () async {
                  await context.push('/screen/06');
                  await reload();
                },
              );
            }
            final vehicle = vehicles.firstWhere(
                (item) => item.id == _vehicleId,
                orElse: () => vehicles.first);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: DropdownButtonFormField<String>(
                    value: vehicle.id,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Araç'),
                    items: [
                      for (final item in vehicles)
                        DropdownMenuItem(
                          value: item.id,
                          child: Text('${item.title} • ${item.plateLabel}',
                              overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (value) => setState(() => _vehicleId = value),
                  ),
                ),
                Expanded(
                  child: LiveStream<List<MaintenanceRecord>>(
                    key: ValueKey(vehicle.id),
                    create: () =>
                        MaintenanceRepository().watchRecords(vehicle.id),
                    builder: (_, records) => _records(vehicle, records),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _add(VehicleModel vehicle) =>
      Navigator.of(context).push<bool>(MaterialPageRoute(
          builder: (_) => MaintenanceRecordForm(
              vehicleId: vehicle.id, currentMileage: vehicle.mileage)));

  Widget _records(VehicleModel vehicle, List<MaintenanceRecord> records) {
    if (records.isEmpty) {
      return AppStateView(
        icon: Icons.build_outlined,
        title: 'Bakım kaydı yok',
        description: 'Bu araç için ilk bakım kaydını ekleyin.',
        actionLabel: 'Bakım kaydı ekle',
        onAction: () => _add(vehicle),
      );
    }
    final total = records.fold<double>(0, (value, item) => value + item.cost);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('${records.length} kayıt • Toplam ${formatPrice(total)}',
            style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        for (final item in records)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const Icon(Icons.build_circle_outlined,
                  color: AppColors.blue),
              title: Text(item.category,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text([
                '${formatDate(item.date)} • ${item.mileage} km',
                if (item.serviceName.isNotEmpty) item.serviceName,
                if (item.description.isNotEmpty) item.description,
              ].join('\n')),
              trailing: Text(formatPrice(item.cost),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        OutlinedButton.icon(
          onPressed: () => _add(vehicle),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Bakım kaydı ekle'),
        ),
      ],
    );
  }
}
