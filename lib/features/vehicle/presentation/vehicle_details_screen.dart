import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';
import 'package:king_auto/features/vehicle/presentation/maintenance_passport_card.dart';

class VehicleDetailsScreen extends StatefulWidget {
  const VehicleDetailsScreen({super.key, this.vehicle});

  final VehicleModel? vehicle;

  @override
  State<VehicleDetailsScreen> createState() => _VehicleDetailsScreenState();
}

class _VehicleDetailsScreenState extends State<VehicleDetailsScreen> {
  final _repository = VehicleRepository();
  late final TextEditingController _mileageController;

  @override
  void initState() {
    super.initState();
    _mileageController =
        TextEditingController(text: '${widget.vehicle?.mileage ?? ''}');
  }

  @override
  void dispose() {
    _mileageController.dispose();
    super.dispose();
  }

  Future<void> _setDefault() async {
    final vehicle = widget.vehicle;
    if (vehicle == null) return;
    try {
      await _repository.setDefaultVehicle(vehicle.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Varsayılan araç güncellendi')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError
                ? error.message
                : 'Varsayılan araç güncellenemedi.',
          ),
        ),
      );
    }
  }

  Future<void> _updateMileage() async {
    final vehicle = widget.vehicle;
    final mileage = int.tryParse(
      _mileageController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    if (vehicle == null || mileage == null) return;
    try {
      await _repository.updateMileage(vehicle.id, mileage);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kilometre bilgisi güncellendi')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError
                ? error.message
                : 'Kilometre bilgisi güncellenemedi.',
          ),
        ),
      );
    }
  }

  Future<void> _deleteVehicle() async {
    final vehicle = widget.vehicle;
    if (vehicle == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aracı sil'),
        content: Text(
          '${vehicle.brand} ${vehicle.model} aracını garajınızdan silmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.deleteVehicle(vehicle.id);
      if (!mounted) return;
      context.go('/screen/26');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError ? error.message : 'Araç silinemedi.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = widget.vehicle;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => context.go('/screen/26'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text(
          'Araç detayları',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: vehicle == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Araç bilgileri yüklenemedi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            )
          : ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Container(
                  height: 190,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF101B2D), Color(0xFF1B3150)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.directions_car_filled_rounded,
                      color: AppColors.cyan,
                      size: 108,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  '${vehicle.brand} ${vehicle.model}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${vehicle.modelYear}  •  ${vehicle.plate}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 18),
                _DetailRow(label: 'Model yılı', value: vehicle.modelYear),
                _DetailRow(
                  label: 'Kilometre',
                  value: '${vehicle.mileage} km',
                ),
                _DetailRow(label: 'Yakıt', value: vehicle.fuelType),
                _DetailRow(label: 'Vites', value: vehicle.transmission),
                if ((vehicle.engineSize ?? '').isNotEmpty)
                  _DetailRow(
                    label: 'Motor',
                    value: vehicle.engineSize!,
                  ),
                MaintenancePassportCard(
                  vehicleId: vehicle.id,
                  currentMileage: vehicle.mileage,
                  nextMaintenanceDate: vehicle.nextMaintenanceDate,
                  nextMaintenanceMileage: vehicle.nextMaintenanceMileage,
                  inspectionDueDate: vehicle.inspectionDueDate,
                  insuranceDueDate: vehicle.insuranceDueDate,
                  cascoDueDate: vehicle.cascoDueDate,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _mileageController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Kilometre güncelle',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final changed = await context.push<bool>('/screen/06', extra: vehicle);
                    if (changed == true && mounted) context.go('/screen/26');
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Araç bilgilerini düzenle'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _updateMileage,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                  child: const Text('Kilometreyi kaydet'),
                ),
                const SizedBox(height: 10),
                if (!vehicle.isDefault)
                  OutlinedButton(
                    onPressed: _setDefault,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                    ),
                    child: const Text('Varsayılan araç yap'),
                  ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => context.push('/screen/28'),
                  child: const Text('Bakım geçmişini görüntüle'),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _deleteVehicle,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                  ),
                  child: const Text('Aracı sil'),
                ),
              ],
            ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
