import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/errors/friendly_error.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/utils/formatters.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import 'package:king_auto/core/widgets/form_sheet.dart';
import 'package:king_auto/features/maintenance/presentation/maintenance_record_form.dart';
import 'package:king_auto/features/vehicle/data/maintenance_record.dart';
import 'package:king_auto/features/vehicle/data/maintenance_repository.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';

class MaintenancePassportCard extends StatefulWidget {
  const MaintenancePassportCard(
      {super.key, required this.vehicle, required this.onChanged});

  final VehicleModel vehicle;

  /// Called after the vehicle row changed on the server.
  final Future<void> Function() onChanged;

  @override
  State<MaintenancePassportCard> createState() =>
      _MaintenancePassportCardState();
}

class _MaintenancePassportCardState extends State<MaintenancePassportCard> {
  late final Stream<List<MaintenanceRecord>> _records =
      MaintenanceRepository().watchRecords(widget.vehicle.id);

  static final _datePattern = RegExp(r'^(\d{1,2})\.(\d{1,2})\.(\d{4})$');

  static DateTime? _parseDate(String value) {
    final match = _datePattern.firstMatch(value.trim());
    if (match == null) return null;
    final day = int.parse(match[1]!), month = int.parse(match[2]!);
    // Noon keeps the calendar day the same after the UTC conversion.
    final date = DateTime(int.parse(match[3]!), month, day, 12);
    return date.day == day && date.month == month ? date : null;
  }

  Future<void> _addRecord() async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => MaintenanceRecordForm(
            vehicleId: widget.vehicle.id,
            currentMileage: widget.vehicle.mileage)));
    if (saved == true) await widget.onChanged();
  }

  Future<void> _editSchedule() async {
    final vehicle = widget.vehicle;
    SheetField date(String key, String label, DateTime? value) => SheetField(
          key: key,
          label: label,
          hint: 'GG.AA.YYYY',
          initial: value == null ? '' : formatDate(value),
          keyboard: TextInputType.datetime,
          validate: (text) => text.trim().isNotEmpty && _parseDate(text) == null
              ? 'Tarihi GG.AA.YYYY biçiminde girin.'
              : null,
        );
    final saved = await showFormSheet(
      context,
      title: 'Bakım takvimi',
      description: 'Takip etmek istemediğiniz alanları boş bırakın.',
      fields: [
        date('maintenance', 'Sonraki bakım tarihi',
            vehicle.nextMaintenanceDate),
        SheetField(
          key: 'mileage',
          label: 'Sonraki bakım kilometresi',
          initial: vehicle.nextMaintenanceMileage?.toString() ?? '',
          keyboard: TextInputType.number,
          validate: (text) => text.trim().isNotEmpty &&
                  (int.tryParse(text.trim()) ?? -1) < 0
              ? 'Geçerli kilometre girin.'
              : null,
        ),
        date('inspection', 'Muayene tarihi', vehicle.inspectionDueDate),
        date('insurance', 'Trafik sigortası bitişi', vehicle.insuranceDueDate),
        date('casco', 'Kasko bitişi', vehicle.cascoDueDate),
      ],
      submitLabel: 'Kaydet',
      onSubmit: (values) => VehicleRepository().updateHealthSchedule(
        vehicleId: vehicle.id,
        nextMaintenanceDate: _parseDate(values['maintenance']!),
        nextMaintenanceMileage: int.tryParse(values['mileage']!),
        inspectionDueDate: _parseDate(values['inspection']!),
        insuranceDueDate: _parseDate(values['insurance']!),
        cascoDueDate: _parseDate(values['casco']!),
      ),
    );
    if (!saved || !mounted) return;
    showMessage(context, 'Bakım takvimi kaydedildi.');
    await widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = widget.vehicle;
    return Container(
      margin: const EdgeInsets.only(top: 22),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Araç sağlık pasaportu',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                  onPressed: _editSchedule,
                  tooltip: 'Takvimi düzenle',
                  icon: const Icon(Icons.event_note_outlined,
                      color: AppColors.blue)),
              IconButton(
                  onPressed: _addRecord,
                  tooltip: 'Bakım kaydı ekle',
                  icon: const Icon(Icons.add_circle_outline,
                      color: AppColors.blue)),
            ],
          ),
          _scheduleLine('Sonraki bakım', vehicle.nextMaintenanceDate,
              vehicle.nextMaintenanceMileage),
          _scheduleLine('Muayene', vehicle.inspectionDueDate, null),
          _scheduleLine('Trafik sigortası', vehicle.insuranceDueDate, null),
          _scheduleLine('Kasko', vehicle.cascoDueDate, null),
          const SizedBox(height: 10),
          StreamBuilder<List<MaintenanceRecord>>(
            stream: _records,
            builder: (context, snapshot) {
              if (snapshot.hasError && !snapshot.hasData) {
                return Text(friendlyError(snapshot.error!),
                    style: const TextStyle(color: AppColors.textSecondary));
              }
              if (!snapshot.hasData) return const LinearProgressIndicator();
              final rows = snapshot.data!;
              if (rows.isEmpty) {
                return const Text(
                    'Henüz bakım kaydı yok. İlk kaydınızı ekleyin.',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 13));
              }
              return Column(
                children: [
                  for (final row in rows.take(3))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.build_circle_outlined,
                          color: AppColors.blue),
                      title: Text(row.category,
                          style:
                              const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text([
                        formatDate(row.date),
                        '${row.mileage} km',
                        if (row.serviceName.isNotEmpty) row.serviceName,
                      ].join(' • ')),
                      trailing: Text(formatPrice(row.cost),
                          style:
                              const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                ],
              );
            },
          ),
          TextButton(
            onPressed: () => context.push('/screen/28?vehicle=${vehicle.id}'),
            child: const Text('Tüm bakım geçmişi'),
          ),
        ],
      ),
    );
  }

  Widget _scheduleLine(String label, DateTime? date, int? mileage) {
    final value = [
      if (date != null) formatDate(date),
      if (mileage != null) '$mileage km',
    ].join(' • ');
    final overdue = (date != null && date.isBefore(DateTime.now())) ||
        (mileage != null && mileage <= widget.vehicle.mileage);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary))),
          Text(value.isEmpty ? 'Eklenmedi' : value,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: overdue
                      ? const Color(0xFFDC2626)
                      : AppColors.textPrimary)),
        ],
      ),
    );
  }
}
