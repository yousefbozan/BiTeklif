import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/errors/friendly_error.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/core/utils/formatters.dart';
import 'package:king_auto/core/utils/image_input.dart';
import 'package:king_auto/core/widgets/app_state_view.dart';
import 'package:king_auto/features/mechanics/data/mechanic_model.dart';
import 'package:king_auto/features/mechanics/data/mechanic_repository.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';
import '../data/service_request_model.dart';
import '../data/service_request_repository.dart';

class ServiceRequestScreen extends StatefulWidget {
  const ServiceRequestScreen(
      {super.key, this.categoryId, this.businessId, this.draft});

  final String? categoryId;
  final String? businessId;

  /// An unsent request to complete instead of creating a new one.
  final ServiceRequestModel? draft;

  @override
  State<ServiceRequestScreen> createState() => _ServiceRequestState();
}

typedef _FormData = ({
  List<VehicleModel> vehicles,
  List<ServiceCategory> categories,
  List<MechanicModel> mechanics,
});

class _ServiceRequestState extends State<ServiceRequestScreen> {
  final _requests = ServiceRequestRepository();
  final _vehiclesRepository = VehicleRepository();
  final _description = TextEditingController();
  final _mechanicsRepository = MechanicRepository();
  final List<RequestPhoto> _photos = [];
  final Set<String> _businessIds = {};
  String? _draftId;
  int _step = 0;
  VehicleModel? _vehicle;
  ServiceCategory? _category;
  DateTime? _date;
  String? _time;
  DeliveryPreference _delivery = DeliveryPreference.selfDropOff;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    if (draft != null) {
      _draftId = draft.id;
      _description.text = draft.description;
      _delivery = draft.deliveryPreference;
    }
    if (widget.businessId != null) _businessIds.add(widget.businessId!);
  }

  Future<_FormData> _load() async {
    final results = await Future.wait([
      _vehiclesRepository.fetchVehicles(),
      _requests.fetchCategories(),
      _mechanicsRepository.fetchMechanics(),
    ]);
    return (
      vehicles: results[0] as List<VehicleModel>,
      categories: results[1] as List<ServiceCategory>,
      mechanics: (results[2] as List<MechanicModel>)
          .where((item) => item.businessId != null)
          .toList(),
    );
  }

  @override
  void dispose() {
    _description.dispose();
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
          title: const Text('Servis talebi oluştur',
              style: TextStyle(fontWeight: FontWeight.w800))),
      body: SessionGate(
        description: 'Servis talebi oluşturmak için giriş yapın.',
        builder: (_) => AsyncLoader<_FormData>(
          load: _load,
          builder: (context, data, reload) {
            if (data.vehicles.isEmpty) {
              return AppStateView(
                  icon: Icons.directions_car_outlined,
                  title: 'Önce bir araç ekleyin',
                  description: 'Talep oluşturmak için kayıtlı araç gerekir.',
                  actionLabel: 'Araç ekle',
                  onAction: () async {
                    await context.push('/screen/06');
                    await reload();
                  });
            }
            if (data.categories.isEmpty) {
              return const AppStateView(
                  icon: Icons.category_outlined,
                  title: 'Hizmet kategorisi bulunamadı',
                  description: 'Şu anda talep açılabilecek bir hizmet yok.');
            }
            _selectDefaults(data);
            return Column(children: [
              Expanded(
                  child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                    _progress,
                    _body(data),
                    if (_error != null)
                      Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(_error!,
                              style:
                                  const TextStyle(color: Color(0xFFDC2626)))),
                  ])),
              _footer
            ]);
          },
        ),
      ),
    );
  }

  void _selectDefaults(_FormData data) {
    final vehicles = data.vehicles;
    final vehicleId = _vehicle?.id ?? widget.draft?.vehicleId;
    _vehicle = vehicles.firstWhere((item) => item.id == vehicleId,
        orElse: () => vehicles.firstWhere((item) => item.isDefault,
            orElse: () => vehicles.first));
    final categoryId =
        _category?.id ?? widget.draft?.categoryId ?? widget.categoryId;
    _category = data.categories.firstWhere((item) => item.id == categoryId,
        orElse: () => data.categories.first);
    final available = data.mechanics.map((item) => item.businessId).toSet();
    _businessIds.removeWhere((id) => !available.contains(id));
  }

  Widget get _progress =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Adım ${_step + 1} / 7',
            style: const TextStyle(
                color: AppColors.blue, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: (_step + 1) / 7),
        const SizedBox(height: 24)
      ]);
  Widget _body(_FormData data) => switch (_step) {
        0 => _vehicleStep(data.vehicles),
        1 => _categoryStep(data.categories),
        2 => _descriptionStep,
        3 => _dateStep,
        4 => _serviceStep(data.mechanics),
        5 => _deliveryStep,
        _ => _reviewStep(data.mechanics)
      };
  Widget _heading(String title, String subtitle) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        Text(subtitle, style: const TextStyle(color: AppColors.textSecondary))
      ]);
  Widget _vehicleStep(List<VehicleModel> vehicles) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(
            'Hangi araç için?', 'Servis talebinizde kullanılacak aracı seçin.'),
        const SizedBox(height: 18),
        for (final vehicle in vehicles)
          _choice(
              '${vehicle.brand} ${vehicle.model}',
              '${vehicle.plate} • ${vehicle.mileage} km',
              _vehicle?.id == vehicle.id,
              () => setState(() => _vehicle = vehicle))
      ]);
  Widget _categoryStep(List<ServiceCategory> categories) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(
            'Hangi hizmete ihtiyacınız var?', 'Bir hizmet kategorisi seçin.'),
        const SizedBox(height: 18),
        for (final item in categories)
          _choice(item.name, item.description ?? '', _category?.id == item.id,
              () => setState(() => _category = item))
      ]);
  Widget get _descriptionStep =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(
            'Sorunu anlatın', 'Ustanın hazırlanabilmesi için detay ekleyin.'),
        const SizedBox(height: 18),
        TextField(
            controller: _description,
            maxLines: 6,
            decoration: const InputDecoration(
                hintText: 'Örn. Fren yaparken ses geliyor...',
                alignLabelWithHint: true)),
        const SizedBox(height: 16),
        if (_photos.isNotEmpty) ...[
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final photo in _photos)
              Stack(children: [
                ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(photo.bytes,
                        width: 84, height: 84, fit: BoxFit.cover)),
                Positioned(
                    right: 0,
                    top: 0,
                    child: IconButton.filled(
                        tooltip: 'Fotoğrafı kaldır',
                        visualDensity: VisualDensity.compact,
                        iconSize: 16,
                        onPressed: () => setState(() => _photos.remove(photo)),
                        icon: const Icon(Icons.close_rounded))),
              ])
          ]),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
            onPressed: _photos.length >= ServiceRequestRepository.maxPhotos
                ? null
                : _addPhoto,
            icon: const Icon(Icons.add_a_photo_outlined),
            label: Text(
                'Fotoğraf ekle (${_photos.length}/${ServiceRequestRepository.maxPhotos})')),
        const SizedBox(height: 6),
        const Text(
            'Fotoğrafları yalnızca siz ve talebi ilettiğiniz işletmeler görebilir.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12))
      ]);
  Widget get _dateStep =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading('Tarih ve saat seçin', 'Geçmiş tarih seçilemez.'),
        const SizedBox(height: 18),
        ListTile(
            contentPadding: EdgeInsets.zero,
            tileColor: AppColors.white,
            leading: const Icon(Icons.calendar_month_outlined,
                color: AppColors.blue),
            title: Text(_date == null
                ? 'Tarih seçin'
                : formatDate(_date!)),
            onTap: _pickDate),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
            value: _time,
            hint: const Text('Saat aralığı seçin'),
            items: const [
              '09:00 - 11:00',
              '11:00 - 13:00',
              '14:00 - 16:00',
              '16:00 - 18:00'
            ]
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) => setState(() => _time = value),
            decoration: const InputDecoration(labelText: 'Uygun saat'))
      ]);
  Widget _serviceStep(List<MechanicModel> mechanics) {
    final businesses = <String, List<MechanicModel>>{};
    for (final item in mechanics) {
      businesses.putIfAbsent(item.businessId!, () => []).add(item);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _heading('Servis seçimi',
          'Talebiniz yalnızca seçtiğiniz işletmelere iletilir (en fazla 10).'),
      const SizedBox(height: 18),
      if (businesses.isEmpty)
        const Card(
            child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                    'Şu anda talep kabul eden bir işletme yok. Daha sonra tekrar deneyin.'))),
      for (final entry in businesses.entries)
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: CheckboxListTile(
            value: _businessIds.contains(entry.key),
            onChanged: (selected) => setState(() {
              if (selected != true) {
                _businessIds.remove(entry.key);
              } else if (_businessIds.length < 10) {
                _businessIds.add(entry.key);
              }
            }),
            title: Text(entry.value.first.businessName ?? 'İşletme',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text([
              if (entry.value.first.address != null) entry.value.first.address!,
              entry.value
                  .map((item) => item.rating == null
                      ? item.name
                      : '${item.name} ★ ${item.rating!.toStringAsFixed(1)}')
                  .join(', '),
            ].join('\n')),
          ),
        ),
    ]);
  }

  Widget get _deliveryStep =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(
            'Teslim seçeneği', 'Aracınızı nasıl teslim edeceğinizi seçin.'),
        const SizedBox(height: 18),
        _choice(
            'Aracı servise kendim götüreceğim',
            'Servis adresine kendiniz teslim edin.',
            _delivery == DeliveryPreference.selfDropOff,
            () => setState(() => _delivery = DeliveryPreference.selfDropOff)),
        _choice(
            'Vale hizmeti istiyorum',
            'Vale rezervasyonu sonraki aşamada tamamlanır.',
            _delivery == DeliveryPreference.valet,
            () => setState(() => _delivery = DeliveryPreference.valet))
      ]);
  Widget _reviewStep(List<MechanicModel> mechanics) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading('Talebinizi kontrol edin',
            'Göndermeden önce bilgileri doğrulayın.'),
        const SizedBox(height: 18),
        _summary('Araç',
            '${_vehicle!.brand} ${_vehicle!.model} • ${_vehicle!.plate}'),
        _summary('Hizmet', _category!.name),
        _summary('Açıklama', _description.text.trim()),
        if (_photos.isNotEmpty)
          _summary('Fotoğraf', '${_photos.length} fotoğraf'),
        _summary(
            'İşletmeler',
            {
              for (final item in mechanics)
                if (_businessIds.contains(item.businessId))
                  item.businessName ?? 'İşletme'
            }.join(', ')),
        _summary(
            'Tarih',
            _date == null
                ? 'Belirtilmedi'
                : '${formatDate(_date!)} • ${_time ?? 'Saat belirtilmedi'}'),
        _summary(
            'Teslim',
            _delivery == DeliveryPreference.valet
                ? 'Vale hizmeti'
                : 'Kendim götüreceğim'),
      ]);
  Widget _summary(String label, String value) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      subtitle:
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)));
  Widget _choice(
          String title, String subtitle, bool selected, VoidCallback onTap) =>
      Card(
          color: selected ? const Color(0xFFEAF1FF) : AppColors.white,
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
              onTap: onTap,
              leading: Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? AppColors.blue : AppColors.textSecondary),
              title: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: subtitle.isEmpty ? null : Text(subtitle)));
  Widget get _footer => SafeArea(
      top: false,
      child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            if (_step > 0)
              Expanded(
                  child: OutlinedButton(
                      onPressed:
                          _loading ? null : () => setState(() {
                                _step--;
                                _error = null;
                              }),
                      child: const Text('Geri'))),
            if (_step > 0) const SizedBox(width: 10),
            Expanded(
                child: FilledButton(
                    onPressed: _loading ? null : _next,
                    child: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : Text(_step == 6 ? 'Talebi gönder' : 'Devam et')))
          ])));
  Future<void> _pickDate() async {
    final date = await showDatePicker(
        context: context,
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 180)),
        initialDate: DateTime.now());
    if (date != null) setState(() => _date = date);
  }

  Future<void> _addPhoto() async {
    try {
      final image = await pickImage();
      if (image == null || !mounted) return;
      setState(() => _photos.add(RequestPhoto(
          bytes: image.bytes,
          extension: image.extension,
          mimeType: image.mimeType)));
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  DateTime get _preferredAt => DateTime(_date!.year, _date!.month, _date!.day,
      int.parse(_time!.substring(0, 2)));

  String? get _stepProblem {
    if (_step == 2 && _description.text.trim().isEmpty) {
      return 'Lütfen sorunu veya talebinizi kısaca açıklayın.';
    }
    if (_step == 3) {
      if (_date == null || _time == null) {
        return 'Lütfen tarih ve saat seçin.';
      }
      if (_preferredAt.isBefore(DateTime.now())) {
        return 'Seçtiğiniz saat geçti. Daha ileri bir saat seçin.';
      }
    }
    if (_step == 4 && _businessIds.isEmpty) {
      return 'Lütfen en az bir işletme seçin.';
    }
    return null;
  }

  void _next() {
    final problem = _stepProblem;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    if (_step < 6) {
      setState(() {
        _error = null;
        _step++;
      });
    } else {
      _submit();
    }
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final request = await _requests.createRequest(
        ServiceRequestModel(
            id: '',
            userUid: _requests.uid ?? '',
            vehicleId: _vehicle!.id,
            serviceCategory: _category!.name,
            categoryId: _category!.id,
            description: _description.text.trim(),
            preferredDate: _preferredAt,
            timeSlot: _time,
            deliveryPreference: _delivery,
            status: ServiceRequestStatus.submitted),
        businessIds: _businessIds.toList(),
        photos: List.of(_photos),
        draftId: _draftId,
        onDraftSaved: (id) => _draftId = id,
        onPhotoUploaded: _photos.remove,
      );
      if (mounted) {
        if (_delivery == DeliveryPreference.valet) {
          context.go('/screen/11?request=${request.id}');
        } else {
          context.go('/screen/21');
        }
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = _draftId == null
            ? friendlyError(error)
            : '${friendlyError(error)}\nTalebiniz taslak olarak kaydedildi; tekrar göndermeyi deneyebilirsiniz.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
