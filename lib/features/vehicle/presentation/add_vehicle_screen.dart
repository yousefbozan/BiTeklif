import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/errors/friendly_error.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';

class AddVehicleScreen extends StatefulWidget {
  const AddVehicleScreen({super.key, this.vehicle});

  final VehicleModel? vehicle;

  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _yearController = TextEditingController();
  final _plateController = TextEditingController();
  final _mileageController = TextEditingController();
  final _engineController = TextEditingController();
  final _repository = VehicleRepository();
  String _fuelType = 'Benzin';
  String _transmission = 'Otomatik';
  bool _isDefault = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final vehicle = widget.vehicle;
    if (vehicle != null) {
      _brandController.text = vehicle.brand;
      _modelController.text = vehicle.model;
      _yearController.text = vehicle.modelYear;
      _plateController.text = vehicle.plate;
      _mileageController.text = '${vehicle.mileage}';
      _engineController.text = vehicle.engineSize ?? '';
      _fuelType = vehicle.fuelType;
      _transmission = vehicle.transmission;
      _isDefault = vehicle.isDefault;
    }
  }

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _plateController.dispose();
    _mileageController.dispose();
    _engineController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final uid = _repository.currentUid;
      if (uid == null) {
        throw StateError('Aktif Supabase oturumu bulunamadı.');
      }
      final vehicle = VehicleModel(
        id: widget.vehicle?.id ?? '',
        ownerUid: uid,
        brand: _brandController.text.trim(),
        model: _modelController.text.trim(),
        modelYear: _yearController.text.trim(),
        plate: _plateController.text.trim().toUpperCase(),
        fuelType: _fuelType,
        transmission: _transmission,
        mileage: int.parse(_mileageController.text.replaceAll(
          RegExp(r'[^0-9]'),
          '',
        )),
        engineSize: _engineController.text.trim().isEmpty
            ? null
            : _engineController.text.trim(),
        lastMaintenanceDate: widget.vehicle?.lastMaintenanceDate,
        lastMaintenanceMileage: widget.vehicle?.lastMaintenanceMileage,
        nextMaintenanceDate: widget.vehicle?.nextMaintenanceDate,
        nextMaintenanceMileage: widget.vehicle?.nextMaintenanceMileage,
        inspectionDueDate: widget.vehicle?.inspectionDueDate,
        insuranceDueDate: widget.vehicle?.insuranceDueDate,
        cascoDueDate: widget.vehicle?.cascoDueDate,
        isDefault: _isDefault,
      );
      if (widget.vehicle == null) {
        await _repository.addVehicle(vehicle);
      } else {
        await _repository.updateVehicle(vehicle);
      }
      if (!mounted) return;
      if (widget.vehicle == null) {
        context.go('/screen/56');
      } else {
        context.pop(true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(error,
            fallback: 'Araç kaydedilirken bir hata oluştu.');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context, fallback: '/screen/26'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: Text(
          widget.vehicle == null ? 'Araç ekle' : 'Araç bilgilerini düzenle',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  children: [
                    const Text(
                      'Aracınızı garajınıza ekleyin.',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 25,
                        height: 1.12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Araç bilgileri bakım geçmişiniz ve servis işlemleriniz için kullanılır.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (!_repository.isConfigured)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7E6),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFF0C36A),
                          ),
                        ),
                        child: const Text(
                          'Araç kaydedilemez: uygulamanın sunucu yapılandırması eksik.',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    _Field(
                      controller: _brandController,
                      label: 'Marka',
                      hint: 'Örn. Volkswagen',
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Marka boş bırakılamaz.'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    _Field(
                      controller: _modelController,
                      label: 'Model',
                      hint: 'Örn. Golf',
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Model boş bırakılamaz.'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _Field(
                            controller: _yearController,
                            label: 'Model yılı',
                            hint: '2020',
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              final year = int.tryParse(value?.trim() ?? '');
                              if (year == null || year < 1950 || year > 2030) {
                                return 'Geçerli bir yıl girin.';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Field(
                            controller: _mileageController,
                            label: 'Kilometre',
                            hint: '68450',
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              final km = int.tryParse(
                                (value ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
                              );
                              if (km == null || km < 0) {
                                return 'Geçerli km girin.';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _Field(
                      controller: _plateController,
                      label: 'Plaka',
                      hint: '34 ABC 123',
                      textCapitalization: TextCapitalization.characters,
                      validator: (value) {
                        final plate = (value ?? '')
                            .trim()
                            .replaceAll(' ', '')
                            .toUpperCase();
                        if (plate.isEmpty) return 'Plaka boş bırakılamaz.';
                        if (plate.length < 5) return 'Geçerli bir plaka girin.';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    _ChoiceField(
                      label: 'Yakıt türü',
                      value: _fuelType,
                      values: const [
                        'Benzin',
                        'Dizel',
                        'Hibrit',
                        'Elektrikli',
                        'LPG'
                      ],
                      onChanged: (value) => setState(() => _fuelType = value),
                    ),
                    const SizedBox(height: 14),
                    _ChoiceField(
                      label: 'Vites türü',
                      value: _transmission,
                      values: const ['Otomatik', 'Manuel'],
                      onChanged: (value) =>
                          setState(() => _transmission = value),
                    ),
                    const SizedBox(height: 14),
                    _Field(
                      controller: _engineController,
                      label: 'Motor hacmi (isteğe bağlı)',
                      hint: '1.5 TSI',
                    ),
                    const SizedBox(height: 12),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _isDefault,
                      onChanged: (value) =>
                          setState(() => _isDefault = value ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Varsayılan araç olarak seç',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Color(0xFFDC2626),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  24,
                  12,
                  24,
                  12 + MediaQuery.paddingOf(context).bottom,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(color: AppColors.border),
                  ),
                ),
                child: FilledButton(
                  onPressed: _loading ? null : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Aracı kaydet',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.sentences,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
      ),
    );
  }
}

class _ChoiceField extends StatelessWidget {
  const _ChoiceField({
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> values;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          items: values
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(item),
                ),
              )
              .toList(),
          onChanged: (newValue) {
            if (newValue != null) onChanged(newValue);
          },
          decoration: const InputDecoration(),
        ),
      ],
    );
  }
}
