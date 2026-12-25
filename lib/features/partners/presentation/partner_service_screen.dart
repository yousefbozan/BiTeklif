import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import '../data/partner_service_repository.dart';

enum PartnerServiceType { towing, carWash, inspection }

class PartnerServiceScreen extends StatefulWidget {
  const PartnerServiceScreen({super.key, required this.type});
  final PartnerServiceType type;
  @override
  State<PartnerServiceScreen> createState() => _PartnerServiceState();
}

class _PartnerServiceState extends State<PartnerServiceScreen> {
  final _repository = PartnerServiceRepository();
  final _address = TextEditingController();
  final _target = TextEditingController();
  final _description = TextEditingController();
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String _time = '09:00';
  String? _error;
  bool _loading = false;

  String get _title => switch (widget.type) {
        PartnerServiceType.towing => 'Çekici talebi',
        PartnerServiceType.carWash => 'Oto yıkama rezervasyonu',
        PartnerServiceType.inspection => 'Fenni muayene vale',
      };
  @override
  void dispose() {
    _address.dispose();
    _target.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
          leading: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded)),
          title: Text(_title,
              style: const TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text(_title,
            style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
        const SizedBox(height: 18),
        TextField(
            controller: _address,
            decoration:
                const InputDecoration(labelText: 'Mevcut konum / adres')),
        const SizedBox(height: 14),
        TextField(
            controller: _target,
            decoration: InputDecoration(
                labelText: widget.type == PartnerServiceType.towing
                    ? 'Hedef servis veya adres'
                    : 'Hizmet noktası / adres')),
        const SizedBox(height: 14),
        if (widget.type == PartnerServiceType.carWash)
          const Text(
              'Hizmet ve fiyatlar Supabase işletme verisinden yüklenecek.'),
        if (widget.type == PartnerServiceType.inspection)
          const Text('Muayene, vale ve ek ücretler ayrı gösterilecektir.'),
        const SizedBox(height: 14),
        TextField(
            controller: _description,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Açıklama')),
        const SizedBox(height: 14),
        ListTile(
            tileColor: Colors.white,
            leading: const Icon(Icons.calendar_month_outlined,
                color: AppColors.blue),
            title: Text('${_date.day}.${_date.month}.${_date.year}'),
            onTap: _pickDate),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
            value: _time,
            items: const ['09:00', '11:00', '14:00', '16:00']
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) => setState(() => _time = value ?? _time),
            decoration: const InputDecoration(labelText: 'Saat')),
        const SizedBox(height: 14),
        const Card(
            child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                    'Harita, sağlayıcı, fiyat ve fotoğraf altyapısı yapılandırılmadan sahte veri gösterilmeyecek.'))),
        if (_error != null)
          Text(_error!, style: const TextStyle(color: Colors.red)),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Talep oluştur')),
      ]),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
        context: context,
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 180)),
        initialDate: _date);
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (_address.text.trim().isEmpty || _target.text.trim().isEmpty) {
      setState(() => _error = 'Adres alanlarını doldurun.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = {
        'vehicle_id': null,
        'current_address': _address.text.trim(),
        'target_address': _target.text.trim(),
        'description': _description.text.trim(),
        'scheduled_at': DateTime(_date.year, _date.month, _date.day,
                int.parse(_time.substring(0, 2)))
            .toIso8601String()
      };
      if (widget.type == PartnerServiceType.towing) {
        await _repository.createTowingRequest(values);
      }
      if (widget.type == PartnerServiceType.carWash) {
        await _repository.createCarWashReservation(values);
      }
      if (widget.type == PartnerServiceType.inspection) {
        await _repository.createInspectionRequest(values);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Talebiniz Supabase’e gönderildi.')));
        context.pop();
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
