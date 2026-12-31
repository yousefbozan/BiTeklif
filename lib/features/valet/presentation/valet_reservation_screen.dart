import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/errors/friendly_error.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/utils/formatters.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';
import '../data/valet_model.dart';
import '../data/valet_repository.dart';

class ValetReservationScreen extends StatefulWidget {
  const ValetReservationScreen(
      {super.key, this.requestId, this.inspection = false});
  final String? requestId;

  /// The same valet request, worded for a vehicle inspection station.
  final bool inspection;
  @override
  State<ValetReservationScreen> createState() => _ValetReservationState();
}

class _ValetReservationState extends State<ValetReservationScreen> {
  final _repository = ValetRepository();
  final _pickup = TextEditingController();
  final _service = TextEditingController();
  final _note = TextEditingController();
  final _phone = TextEditingController();
  VehicleModel? _vehicle;
  DateTime? _date;
  String? _time;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _pickup.dispose();
    _service.dispose();
    _note.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
          leading: IconButton(
              tooltip: 'Geri',
              onPressed: () => goBack(context),
              icon: const Icon(Icons.arrow_back_ios_new_rounded)),
          title: Text(
              widget.inspection ? 'Fenni muayene valesi' : 'Vale rezervasyonu',
              style: const TextStyle(fontWeight: FontWeight.w800))),
      body: SessionGate(
          description: 'Vale talebi oluşturmak için giriş yapın.',
          builder: (_) => AsyncLoader<List<VehicleModel>>(
        load: VehicleRepository().fetchVehicles,
        builder: (context, vehicles, reload) {
          if (vehicles.isEmpty) {
            return AppStateView(
                icon: Icons.directions_car_outlined,
                title: 'Önce bir araç ekleyin',
                description: 'Vale talebi için kayıtlı araç gerekir.',
                actionLabel: 'Araç ekle',
                onAction: () async {
                  await context.push('/screen/06');
                  await reload();
                });
          }
          final selected = _vehicle?.id;
          _vehicle = vehicles.firstWhere((item) => item.id == selected,
              orElse: () => vehicles.firstWhere((item) => item.isDefault,
                  orElse: () => vehicles.first));
          return ListView(padding: const EdgeInsets.all(20), children: [
            Text(
                widget.inspection
                    ? 'Aracınızı muayeneye biz götürelim'
                    : 'Aracınız için vale talebi oluşturun',
                style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 18),
            DropdownButtonFormField<VehicleModel>(
                value: _vehicle,
                items: vehicles
                    .map((item) => DropdownMenuItem(
                        value: item,
                        child: Text(
                            '${item.brand} ${item.model} • ${item.plate}')))
                    .toList(),
                onChanged: (value) => setState(() => _vehicle = value),
                decoration: const InputDecoration(labelText: 'Araç')),
            const SizedBox(height: 14),
            TextField(
                controller: _pickup,
                decoration:
                    const InputDecoration(labelText: 'Araç alınacak adres')),
            const SizedBox(height: 14),
            TextField(
                controller: _service,
                decoration: InputDecoration(
                    labelText: widget.inspection
                        ? 'Muayene istasyonu'
                        : 'Teslim edilecek servis adresi')),
            const SizedBox(height: 14),
            TextField(
                controller: _note,
                decoration: const InputDecoration(
                    labelText: 'Adres açıklaması (isteğe bağlı)')),
            const SizedBox(height: 14),
            TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration:
                    const InputDecoration(labelText: 'İletişim telefonu')),
            const SizedBox(height: 14),
            ListTile(
                tileColor: AppColors.white,
                leading: const Icon(Icons.calendar_month_outlined,
                    color: AppColors.blue),
                title: Text(_date == null
                    ? 'Tarih seçin'
                    : formatDate(_date!)),
                onTap: _pickDate),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
                value: _time,
                hint: const Text('Saat aralığı seçin'),
                items: const [
                  '09:00 - 11:00',
                  '11:00 - 13:00',
                  '14:00 - 16:00',
                  '16:00 - 18:00'
                ]
                    .map((item) =>
                        DropdownMenuItem(value: item, child: Text(item)))
                    .toList(),
                onChanged: (value) => setState(() => _time = value),
                decoration: const InputDecoration(labelText: 'Alınma saati')),
            const SizedBox(height: 16),
            const Card(
                child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                        'Talebiniz vale görevlilerine iletilir. Uygulama üzerinden ödeme alınmaz; ücret belirlendiğinde rezervasyonunuzda görünür.'))),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Vale talebi gönder')),
          ]);
        },
      )),
    );
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
        context: context,
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 180)),
        initialDate: DateTime.now());
    if (date != null) setState(() => _date = date);
  }

  Future<void> _submit() async {
    if (_pickup.text.trim().isEmpty ||
        _service.text.trim().isEmpty ||
        _phone.text.trim().isEmpty ||
        _date == null ||
        _time == null) {
      setState(() =>
          _error = 'Lütfen adres, telefon, tarih ve saat alanlarını doldurun.');
      return;
    }
    final scheduledAt = DateTime(_date!.year, _date!.month, _date!.day,
        int.parse(_time!.substring(0, 2)));
    if (scheduledAt.isBefore(DateTime.now())) {
      setState(() =>
          _error = 'Seçtiğiniz saat geçti. Daha ileri bir saat seçin.');
      return;
    }
    if (_phone.text.replaceAll(RegExp(r'[^0-9]'), '').length < 10) {
      setState(() => _error = 'Geçerli bir telefon numarası girin.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _repository.createReservation(ValetReservation(
          id: '',
          userUid: _repository.uid ?? '',
          vehicleId: _vehicle!.id,
          requestId: widget.requestId,
          pickupAddress: _pickup.text.trim(),
          pickupNote: _note.text.trim(),
          contactPhone: _phone.text.trim(),
          serviceAddress: _service.text.trim(),
          scheduledAt: scheduledAt,
          fee: 0,
          status: ValetStatus.awaitingAssignment));
      if (mounted) context.go('/screen/54');
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
