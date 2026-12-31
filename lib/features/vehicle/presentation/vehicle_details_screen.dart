import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/errors/friendly_error.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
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
  late VehicleModel? _vehicle = widget.vehicle;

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

  /// Shows what the server stored after an edit.
  Future<void> _refresh() async {
    try {
      final fresh = await _repository.fetchVehicle(_vehicle!.id);
      if (fresh == null || !mounted) return;
      setState(() => _vehicle = fresh);
      _mileageController.text = '${fresh.mileage}';
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  Future<void> _setDefault() async {
    final vehicle = _vehicle;
    if (vehicle == null) return;
    try {
      await _repository.setDefaultVehicle(vehicle.id);
      if (!mounted) return;
      showMessage(context, 'Varsayılan araç güncellendi');
      await _refresh();
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  Future<void> _updateMileage() async {
    final vehicle = _vehicle;
    if (vehicle == null) return;
    final mileage = int.tryParse(
      _mileageController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    if (mileage == null) {
      showMessage(context, 'Geçerli bir kilometre girin.');
      return;
    }
    try {
      await _repository.updateMileage(vehicle.id, mileage);
      if (!mounted) return;
      showMessage(context, 'Kilometre bilgisi güncellendi');
      await _refresh();
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  Future<void> _deleteVehicle() async {
    final vehicle = _vehicle;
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
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = _vehicle;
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
          ? AppStateView(
              icon: Icons.directions_car_outlined,
              title: 'Araç seçilmedi',
              description: 'Ayrıntılarını görmek için garajınızdan araç seçin.',
              actionLabel: 'Garaja git',
              onAction: () => context.go('/screen/26'),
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
                  vehicle.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  vehicle.plateLabel,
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
                  vehicle: vehicle,
                  onChanged: _refresh,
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
                    if (changed == true) await _refresh();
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
                OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/vehicle-documents?vehicle=${vehicle.id}'),
                  icon: const Icon(Icons.folder_open_outlined),
                  label: const Text('Belgeler ve fotoğraflar'),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(54)),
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
            value.trim().isEmpty ? 'Belirtilmedi' : value,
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
