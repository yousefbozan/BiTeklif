import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/valet_model.dart';
import '../data/valet_repository.dart';

class TransportReservationScreen extends StatefulWidget {
  const TransportReservationScreen({super.key, this.valetReservationId = ''});
  final String valetReservationId;
  @override
  State<TransportReservationScreen> createState() =>
      _TransportReservationState();
}

class _TransportReservationState extends State<TransportReservationScreen> {
  final _address = TextEditingController();
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String _time = '09:00';
  String? _error;
  bool _loading = false;
  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
          leading: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded)),
          title: const Text('Müşteri ulaşımı',
              style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Servise giderken ulaşımınızı planlayın',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text(
            'Gerçek ulaşım sağlayıcısı entegrasyonu olmadan sürücü atanmaz.',
            style: TextStyle(color: Color(0xFF687386))),
        const SizedBox(height: 22),
        TextField(
            controller: _address,
            decoration: const InputDecoration(labelText: 'Gidilecek adres')),
        const SizedBox(height: 14),
        ListTile(
            tileColor: Colors.white,
            leading: const Icon(Icons.calendar_month_outlined),
            title: Text('${_date.day}.${_date.month}.${_date.year}'),
            onTap: _pickDate),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
            value: _time,
            items: const ['09:00', '11:00', '14:00', '16:00']
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) => setState(() => _time = value ?? _time),
            decoration: const InputDecoration(labelText: 'Ulaşım zamanı')),
        const SizedBox(height: 16),
        const Card(
            child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                    'Tahmini ücret: gerçek sağlayıcı entegrasyonu bekleniyor. Ücretli rezervasyon oluşturulmayacak.'))),
        if (_error != null)
          Text(_error!, style: const TextStyle(color: Colors.red)),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Ulaşım talebi gönder')),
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
    if (_address.text.trim().isEmpty) {
      setState(() => _error = 'Lütfen gidilecek adresi yazın.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ValetRepository().createTransportRequest(TransportReservation(
          id: '',
          userUid: '',
          valetReservationId: widget.valetReservationId,
          destinationAddress: _address.text.trim(),
          scheduledAt: DateTime(_date.year, _date.month, _date.day,
              int.parse(_time.substring(0, 2))),
          estimatedFee: 0,
          status: 'requested'));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Ulaşım talebiniz kaydedildi.')));
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
