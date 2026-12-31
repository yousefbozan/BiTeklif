import 'package:flutter/material.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/image_input.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../vehicle/data/maintenance_repository.dart';
import '../../vehicle/data/vehicle_document_repository.dart';

/// Pops with true once the record is saved.
class MaintenanceRecordForm extends StatefulWidget {
  const MaintenanceRecordForm({
    super.key,
    required this.vehicleId,
    required this.currentMileage,
  });

  final String vehicleId;
  final int currentMileage;

  @override
  State<MaintenanceRecordForm> createState() => _MaintenanceRecordFormState();
}

class _MaintenanceRecordFormState extends State<MaintenanceRecordForm> {
  static const _categories = [
    'Periyodik bakım',
    'Yağ',
    'Filtre',
    'Fren',
    'Akü',
    'Lastik',
    'Diğer',
  ];

  final _form = GlobalKey<FormState>();
  late final _mileage =
      TextEditingController(text: '${widget.currentMileage}');
  final _cost = TextEditingController();
  final _service = TextEditingController();
  final _note = TextEditingController();
  String _category = _categories.first;
  DateTime _date = DateTime.now();
  PickedImage? _image;

  /// Set once the record exists, so a retry only repeats the upload.
  String? _recordId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _mileage.dispose();
    _cost.dispose();
    _service.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1990),
      lastDate: now,
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _pickImage() async {
    try {
      final image = await pickImage();
      if (image != null && mounted) setState(() => _image = image);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    }
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      _recordId ??= await MaintenanceRepository().addRecord(
        vehicleId: widget.vehicleId,
        category: _category,
        date: _date,
        mileage: int.parse(_mileage.text.trim()),
        description: _note.text.trim(),
        serviceName: _service.text.trim(),
        cost: parsePrice(_cost.text) ?? 0,
      );
      if (_image != null) {
        await VehicleDocumentRepository().upload(
          vehicleId: widget.vehicleId,
          type: 'invoice',
          image: _image!,
          maintenanceRecordId: _recordId,
        );
      }
      if (!mounted) return;
      showMessage(context, 'Bakım kaydı eklendi.');
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = _recordId == null
            ? friendlyError(error)
            : 'Bakım kaydı eklendi ancak belge yüklenemedi: ${friendlyError(error)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = _saving || _recordId != null;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
            onPressed: () => Navigator.pop(context, _recordId != null)),
        title: const Text('Bakım kaydı ekle',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'İşlem'),
              items: [
                for (final item in _categories)
                  DropdownMenuItem(value: item, child: Text(item)),
              ],
              onChanged: locked
                  ? null
                  : (value) => setState(() => _category = value ?? _category),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: locked ? null : _pickDate,
              icon: const Icon(Icons.event_outlined),
              label: Text('Tarih: ${formatDate(_date)}'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _service,
              enabled: !locked,
              decoration: const InputDecoration(labelText: 'Servis adı'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _mileage,
              enabled: !locked,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Kilometre'),
              validator: (value) =>
                  (int.tryParse((value ?? '').trim()) ?? -1) < 0
                      ? 'Geçerli kilometre girin.'
                      : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _cost,
              enabled: !locked,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Masraf (₺)'),
              validator: (value) => parsePrice(value ?? '') == null
                  ? 'Geçerli tutar girin.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _note,
              enabled: !locked,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(
                  labelText: 'Yapılan işlem / not', alignLabelWithHint: true),
            ),
            OutlinedButton.icon(
              onPressed: _saving ? null : _pickImage,
              icon: const Icon(Icons.attach_file_rounded),
              label: Text(
                  _image == null
                      ? 'Fatura / fiş fotoğrafı ekle (isteğe bağlı)'
                      : _image!.name,
                  overflow: TextOverflow.ellipsis),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Color(0xFFDC2626))),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving
                  ? 'Kaydediliyor…'
                  : _recordId == null
                      ? 'Kaydet'
                      : 'Belgeyi yeniden yükle'),
            ),
          ],
        ),
      ),
    );
  }
}
