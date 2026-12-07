import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/features/vehicle/data/vehicle_model.dart';
import 'package:king_auto/features/vehicle/data/vehicle_repository.dart';
import '../data/service_request_model.dart';
import '../data/service_request_repository.dart';

class ServiceRequestScreen extends StatefulWidget {
  const ServiceRequestScreen({super.key});
  @override
  State<ServiceRequestScreen> createState() => _ServiceRequestState();
}

class _ServiceRequestState extends State<ServiceRequestScreen> {
  final _requests = ServiceRequestRepository();
  final _vehiclesRepository = VehicleRepository();
  final _description = TextEditingController();
  late Future<List<VehicleModel>> _vehicles;
  final _categories = const [
    'Periyodik bakım',
    'Motor arızası',
    'Fren sistemi',
    'Lastik ve jant',
    'Elektrik ve elektronik',
    'Klima',
    'Kaporta ve boya',
    'Şanzıman',
    'Diğer'
  ];
  int _step = 0;
  VehicleModel? _vehicle;
  String _category = 'Periyodik bakım';
  DateTime? _date;
  String? _time;
  DeliveryPreference _delivery = DeliveryPreference.selfDropOff;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _vehicles = _vehiclesRepository.fetchVehicles();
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
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded)),
          title: const Text('Servis talebi oluştur',
              style: TextStyle(fontWeight: FontWeight.w800))),
      body: FutureBuilder<List<VehicleModel>>(
        future: _vehicles,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _Message(
                title: 'Araçlar yüklenemedi',
                message: snapshot.error.toString(),
                button: 'Garaja git',
                onTap: () => context.go('/screen/26'));
          }
          final vehicles = snapshot.data ?? const <VehicleModel>[];
          if (vehicles.isEmpty) {
            return _Message(
                title: 'Önce bir araç ekleyin',
                message: 'Talep oluşturmak için kayıtlı araç gerekir.',
                button: 'Araç ekle',
                onTap: () => context.push('/screen/06'));
          }
          _vehicle ??= vehicles.firstWhere((item) => item.isDefault,
              orElse: () => vehicles.first);
          return Column(children: [
            Expanded(
                child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [_progress, _body(vehicles)])),
            _footer
          ]);
        },
      ),
    );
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
  Widget _body(List<VehicleModel> vehicles) => switch (_step) {
        0 => _vehicleStep(vehicles),
        1 => _categoryStep,
        2 => _descriptionStep,
        3 => _dateStep,
        4 => _serviceStep,
        5 => _deliveryStep,
        _ => _reviewStep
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
  Widget get _categoryStep =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(
            'Hangi hizmete ihtiyacınız var?', 'Bir hizmet kategorisi seçin.'),
        const SizedBox(height: 18),
        DropdownButtonFormField<String>(
            value: _category,
            items: _categories
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) =>
                setState(() => _category = value ?? _category),
            decoration: const InputDecoration(labelText: 'Hizmet kategorisi'))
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
        OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(Icons.add_a_photo_outlined),
            label: const Text('Fotoğraf ekle')),
        const Text('Fotoğraf yükleme altyapısı henüz yapılandırılmadı.',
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
                : '${_date!.day}.${_date!.month}.${_date!.year}'),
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
  Widget get _serviceStep =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading('Servis seçimi', 'Talebiniz uygun işletmelere iletilecek.'),
        const SizedBox(height: 18),
        const Card(
            child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                    'İşletme paneli hazır olduğunda uygun işletmeler bu talebe teklif gönderebilir.')))
      ]);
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
  Widget get _reviewStep =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading('Talebinizi kontrol edin',
            'Göndermeden önce bilgileri doğrulayın.'),
        const SizedBox(height: 18),
        _summary('Araç',
            '${_vehicle!.brand} ${_vehicle!.model} • ${_vehicle!.plate}'),
        _summary('Hizmet', _category),
        _summary(
            'Açıklama',
            _description.text.isEmpty
                ? 'Açıklama eklenmedi'
                : _description.text),
        _summary(
            'Tarih',
            _date == null
                ? 'Belirtilmedi'
                : '${_date!.day}.${_date!.month}.${_date!.year} • ${_time ?? 'Saat belirtilmedi'}'),
        _summary(
            'Teslim',
            _delivery == DeliveryPreference.valet
                ? 'Vale hizmeti'
                : 'Kendim götüreceğim'),
        if (_error != null)
          Text(_error!, style: const TextStyle(color: Colors.red))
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
          child: ListTile(
              onTap: onTap,
              leading: Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? AppColors.blue : AppColors.textSecondary),
              title: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(subtitle)));
  Widget get _footer => SafeArea(
      top: false,
      child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            if (_step > 0)
              Expanded(
                  child: OutlinedButton(
                      onPressed:
                          _loading ? null : () => setState(() => _step--),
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

  void _next() {
    if (_step == 3 && (_date == null || _time == null)) {
      setState(() => _error = 'Lütfen tarih ve saat seçin.');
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
      final request = await _requests.createRequest(ServiceRequestModel(
          id: '',
          userUid: _requests.uid ?? '',
          vehicleId: _vehicle!.id,
          serviceCategory: _category,
          description: _description.text.trim(),
          preferredDate: _date,
          timeSlot: _time,
          deliveryPreference: _delivery,
          status: ServiceRequestStatus.submitted));
      if (mounted) {
        if (_delivery == DeliveryPreference.valet) {
          context.go('/screen/11', extra: request.id);
        } else {
          context.go('/screen/21', extra: request);
        }
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class _Message extends StatelessWidget {
  const _Message(
      {required this.title,
      required this.message,
      required this.button,
      required this.onTap});
  final String title;
  final String message;
  final String button;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.info_outline_rounded,
                size: 50, color: AppColors.blue),
            const SizedBox(height: 12),
            Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            FilledButton(onPressed: onTap, child: Text(button))
          ])));
}
