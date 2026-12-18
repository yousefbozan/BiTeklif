import 'package:flutter/material.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/features/vehicle/data/maintenance_record.dart';
import 'package:king_auto/features/vehicle/data/maintenance_repository.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';

class MaintenancePassportCard extends StatefulWidget {
  const MaintenancePassportCard({super.key, required this.vehicleId, required this.currentMileage, this.nextMaintenanceDate, this.nextMaintenanceMileage, this.inspectionDueDate, this.insuranceDueDate, this.cascoDueDate});
  final String vehicleId;
  final int currentMileage;
  final DateTime? nextMaintenanceDate;
  final int? nextMaintenanceMileage;
  final DateTime? inspectionDueDate;
  final DateTime? insuranceDueDate;
  final DateTime? cascoDueDate;

  @override
  State<MaintenancePassportCard> createState() => _MaintenancePassportCardState();
}

class _MaintenancePassportCardState extends State<MaintenancePassportCard> {
  final _repository = MaintenanceRepository();
  final _vehicleRepository = VehicleRepository();
  late final Stream<List<MaintenanceRecord>> _records = _repository.watchRecords(widget.vehicleId);

  Future<void> _addRecord() async {
    final key = GlobalKey<FormState>();
    final km = TextEditingController(text: '${widget.currentMileage}');
    final cost = TextEditingController();
    final service = TextEditingController();
    final note = TextEditingController();
    final doc = TextEditingController();
    var category = 'Periyodik bakım';
    final date = DateTime.now();
    final result = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Bakım kaydı ekle'),
      content: Form(key: key, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(value: category, decoration: const InputDecoration(labelText: 'İşlem'), items: ['Periyodik bakım', 'Yağ', 'Filtre', 'Fren', 'Akü', 'Lastik', 'Diğer'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => category = v ?? category),
        TextFormField(controller: service, decoration: const InputDecoration(labelText: 'Servis bilgisi')),
        TextFormField(controller: km, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Kilometre'), validator: (v) => int.tryParse(v ?? '') == null ? 'Geçerli kilometre girin' : null),
        TextFormField(controller: cost, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Masraf (₺)'), validator: (v) => double.tryParse((v ?? '').replaceAll(',', '.')) == null ? 'Geçerli tutar girin' : null),
        TextFormField(controller: note, decoration: const InputDecoration(labelText: 'Yapılan işlem / not')),
        TextFormField(controller: doc, decoration: const InputDecoration(labelText: 'Belge görseli URL (isteğe bağlı)')),
        Padding(padding: const EdgeInsets.only(top: 12), child: Text('Tarih: ${date.day}.${date.month}.${date.year}')),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Vazgeç')), FilledButton(onPressed: () => Navigator.pop(dialogContext, key.currentState?.validate() ?? false), child: const Text('Kaydet'))],
    ));
    if (result == true) {
      try {
        await _repository.addRecord(vehicleId: widget.vehicleId, category: category, date: date, mileage: int.parse(km.text), description: note.text.trim(), serviceName: service.text.trim(), cost: double.parse(cost.text.replaceAll(',', '.')), documentUrl: doc.text.trim().isEmpty ? null : doc.text.trim());
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bakım kaydı eklendi.')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error is StateError ? error.message : 'Kayıt eklenemedi.')));
      }
    }
    km.dispose(); cost.dispose(); service.dispose(); note.dispose(); doc.dispose();
  }

  Future<void> _editSchedule() async {
    final fields = <String, TextEditingController>{
      'nextMaintenanceDate': TextEditingController(text: _dateText(widget.nextMaintenanceDate)),
      'nextMaintenanceMileage': TextEditingController(text: widget.nextMaintenanceMileage?.toString() ?? ''),
      'inspectionDueDate': TextEditingController(text: _dateText(widget.inspectionDueDate)),
      'insuranceDueDate': TextEditingController(text: _dateText(widget.insuranceDueDate)),
      'cascoDueDate': TextEditingController(text: _dateText(widget.cascoDueDate)),
    };
    final labels = {'nextMaintenanceDate': 'Sonraki bakım tarihi', 'nextMaintenanceMileage': 'Sonraki bakım kilometresi', 'inspectionDueDate': 'Muayene tarihi', 'insuranceDueDate': 'Trafik sigortası tarihi', 'cascoDueDate': 'Kasko tarihi'};
    final formKey = GlobalKey<FormState>();
    final save = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Bakım takvimi'),
      content: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [for (final entry in fields.entries) TextFormField(controller: entry.value, keyboardType: entry.key.endsWith('Mileage') ? TextInputType.number : TextInputType.datetime, decoration: InputDecoration(labelText: labels[entry.key], hintText: entry.key.endsWith('Mileage') ? 'örn. 50000' : 'YYYY-AA-GG'), validator: (value) { if ((value ?? '').isEmpty) return null; if (entry.key.endsWith('Mileage')) return int.tryParse(value!) == null ? 'Geçerli kilometre girin' : null; return DateTime.tryParse(value!) == null ? 'YYYY-AA-GG biçiminde tarih girin' : null; })]))),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Vazgeç')), FilledButton(onPressed: () => Navigator.pop(dialogContext, formKey.currentState?.validate() ?? false), child: const Text('Kaydet'))],
    ));
    if (save == true) {
      try {
        DateTime? date(String key) => DateTime.tryParse(fields[key]!.text.trim());
        await _vehicleRepository.updateHealthSchedule(vehicleId: widget.vehicleId, nextMaintenanceDate: date('nextMaintenanceDate'), nextMaintenanceMileage: int.tryParse(fields['nextMaintenanceMileage']!.text), inspectionDueDate: date('inspectionDueDate'), insuranceDueDate: date('insuranceDueDate'), cascoDueDate: date('cascoDueDate'));
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bakım takvimi kaydedildi.')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error is StateError ? error.message : 'Takvim kaydedilemedi.')));
      }
    }
    for (final controller in fields.values) { controller.dispose(); }
  }

  String _dateText(DateTime? date) => date == null ? '' : '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 22), padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Expanded(child: Text('Araç sağlık pasaportu', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary))), IconButton(onPressed: _editSchedule, tooltip: 'Takvimi düzenle', icon: const Icon(Icons.event_note_outlined, color: AppColors.blue)), IconButton(onPressed: _addRecord, tooltip: 'Bakım kaydı ekle', icon: const Icon(Icons.add_circle_outline, color: AppColors.blue))]),
      const Text('Bakım geçmişi ve masraflar', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      const SizedBox(height: 8),
      _scheduleLine('Sonraki bakım', widget.nextMaintenanceDate, widget.nextMaintenanceMileage),
      _scheduleLine('Muayene', widget.inspectionDueDate, null),
      _scheduleLine('Trafik sigortası', widget.insuranceDueDate, null),
      _scheduleLine('Kasko', widget.cascoDueDate, null),
      const SizedBox(height: 10),
      StreamBuilder<List<MaintenanceRecord>>(stream: _records, builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('Bakım kayıtları şu anda yüklenemiyor.', style: TextStyle(color: AppColors.textSecondary));
        if (snapshot.connectionState == ConnectionState.waiting) return const LinearProgressIndicator();
        final rows = snapshot.data ?? const <MaintenanceRecord>[];
        if (rows.isEmpty) return const Text('Henüz bakım kaydı yok. İlk kaydınızı ekleyin.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13));
        return Column(children: [for (final row in rows.take(5)) ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.build_circle_outlined, color: AppColors.blue), title: Text(row.category, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text('${row.date.day}.${row.date.month}.${row.date.year} • ${row.mileage} km${row.serviceName.isEmpty ? '' : ' • ${row.serviceName}'}'), trailing: Text('${row.cost.toStringAsFixed(0)} ₺', style: const TextStyle(fontWeight: FontWeight.w700)))]);
      }),
      const SizedBox(height: 4),
      const Text('Bakım aralıklarını takip edin; kritik uyarılarda profesyonel servise başvurun.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
    ]),
  );

  Widget _scheduleLine(String label, DateTime? date, int? mileage) {
    final value = [
      if (date != null) '${date.day}.${date.month}.${date.year}',
      if (mileage != null) '$mileage km',
    ].join(' • ');
    final overdue = date != null && date.isBefore(DateTime.now());
    return Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))), Text(value.isEmpty ? 'Tarih eklenmedi' : value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: overdue ? const Color(0xFFDC2626) : AppColors.textPrimary))]));
  }
}
