import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:king_auto/features/requests/data/demo_activity_store.dart';
import 'package:image_picker/image_picker.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/features/mechanics/data/service_demo_catalog.dart';

/// UI prototype only. No authentication, booking, storage or payment calls.
class DemoServiceRequestFlow extends StatefulWidget {
  const DemoServiceRequestFlow({super.key, required this.mechanicName,
    required this.price, this.serviceCategory = 'Periyodik Bakım'});

  final String mechanicName;
  final String price;
  final String serviceCategory;

  @override
  State<DemoServiceRequestFlow> createState() => _DemoServiceRequestFlowState();
}

class _DemoServiceRequestFlowState extends State<DemoServiceRequestFlow> {
  static const _vehicle = 'Volkswagen Golf · 34 ABC 123';
  String get _service => widget.serviceCategory;
  static const _deliveries = ['Kendim bırakacağım', 'Vale ile teslim'];
  static const _paleBlue = Color(0xFFE9EEFA);
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _description;

  @override
  void initState() {
    super.initState();
    _description = TextEditingController(
      text: ServiceDemoCatalog.descriptions[_service] ?? 'Aracımın kontrol edilmesini istiyorum.',
    );
  }
  final _picker = ImagePicker();
  final List<Uint8List> _photos = [];
  DateTime _date = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  String _delivery = _deliveries.first;
  int _stage = 0;
  bool _picking = false;
  String _requestNumber = '';

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  String get _dateText {
    const months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
    const weekdays = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma',
      'Cumartesi', 'Pazar'];
    final hour = _time.hour.toString().padLeft(2, '0');
    final minute = _time.minute.toString().padLeft(2, '0');
    return '${_date.day} ${months[_date.month - 1]} '
        '${weekdays[_date.weekday - 1]} · $hour.$minute';
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _chooseDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
    );
    if (!mounted || date == null) return;
    final time = await showTimePicker(context: context, initialTime: _time);
    if (!mounted || time == null) return;
    final appointment = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!appointment.isAfter(DateTime.now())) {
      _message('Lütfen ileri bir tarih ve saat seçin.');
      return;
    }
    setState(() { _date = date; _time = time; });
  }

  Future<void> _chooseDelivery() async {
    final value = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('Teslim seçeneği',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
          for (final option in _deliveries)
            ListTile(title: Text(option),
              trailing: option == _delivery ? const Icon(Icons.check, color: AppColors.blue) : null,
              onTap: () => Navigator.pop(sheetContext, option)),
        ]),
      ),
    );
    if (!mounted || value == null) return;
    setState(() => _delivery = value);
  }

  Future<void> _addPhotos() async {
    if (_picking || _photos.length >= 6) return;
    setState(() => _picking = true);
    try {
      final files = await _picker.pickMultiImage(maxWidth: 1200, maxHeight: 1200);
      if (!mounted) return;
      final added = <Uint8List>[];
      var rejected = false;
      final remaining = 6 - _photos.length;
      for (final file in files) {
        if (added.length >= remaining) { rejected = true; break; }
        final name = file.name.toLowerCase();
        if (!name.endsWith('.jpg') && !name.endsWith('.jpeg') && !name.endsWith('.png')) {
          rejected = true;
          continue;
        }
        added.add(await file.readAsBytes());
      }
      if (!mounted) return;
      setState(() => _photos.addAll(added));
      if (rejected) _message('En fazla 6 adet JPG veya PNG fotoğraf ekleyebilirsiniz.');
    } catch (_) {
      if (mounted) _message('Fotoğraflar açılamadı. Lütfen tekrar deneyin.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit() async {
    if (_stage != 0 || _picking || !(_formKey.currentState?.validate() ?? false)) return;
    final appointment = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
    if (!appointment.isAfter(DateTime.now())) {
      _message('Lütfen geçerli bir servis tarihi seçin.');
      return;
    }
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    setState(() {
      _requestNumber = 'AM-${now.year}-${(now.millisecondsSinceEpoch % 100000).toString().padLeft(5, '0')}';
      _stage = 1;
    });
    await Future<void>.delayed(const Duration(milliseconds: 1700));
    if (!mounted) return;
    DemoActivityStore.add(DemoActivity(
      id: _requestNumber,
      kind: 'SERVİS ONAYI BEKLENİYOR',
      title: _service,
      subtitle: '$_dateText · $_requestNumber',
      detail: '$_vehicle\n${widget.mechanicName}\n$_dateText\n${_description.text}\nTeslim: $_delivery\nDemo talep; gerçek kayıt yapılmadı.',
    ));
    setState(() => _stage = 2);
  }

  Widget _card(Widget child, {Color color = AppColors.white}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
    child: child,
  );

  Widget _field(String label, String value, {VoidCallback? onTap}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 5),
              Text(value, style: const TextStyle(color: AppColors.textPrimary,
                fontSize: 16, fontWeight: FontWeight.w600)),
            ])),
            if (onTap != null) const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
          ]),
        ),
      ),
    ),
  );

  Widget _primary(String title, VoidCallback? onPressed, {bool light = false}) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: light ? _paleBlue : AppColors.blue,
        foregroundColor: light ? AppColors.blue : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      ),
      child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
    ),
  );

  Widget _form() => Form(
    key: _formKey,
    child: ListView(
      key: const ValueKey('form'),
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
      children: [
        if (_service != 'Periyodik Bakım') ...[
          const Text('Aracın için doğru başlangıç.', style: TextStyle(
            color: AppColors.textPrimary, fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          const Text('Bilgilerini kontrol et. Onayın olmadan ek işlem yapılmaz.',
            style: TextStyle(color: AppColors.textSecondary, height: 1.4)),
          const SizedBox(height: 18),
        ],
        _field('Aracınız', _vehicle),
        _field('Hizmet kategorisi', _service),
        _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Sorunu açıklayın', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 4),
          TextFormField(
            controller: _description,
            minLines: 2,
            maxLines: 5,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
            decoration: const InputDecoration.collapsed(hintText: 'Sorunu açıklayın'),
            validator: (value) => (value ?? '').trim().isEmpty ? 'Lütfen sorunu açıklayın.' : null,
          ),
        ])),
        const SizedBox(height: 14),
        _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextButton.icon(
            onPressed: _picking || _photos.length >= 6 ? null : _addPhotos,
            style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: AppColors.blue),
            icon: const Icon(Icons.add_rounded),
            label: Text(_picking ? 'Fotoğraflar açılıyor...' : 'Araç fotoğrafı ekle',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ),
          Text('En fazla 6 fotoğraf · JPG veya PNG (${_photos.length}/6)',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          if (_photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < _photos.length; i++)
                Stack(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(
                    _photos[i], width: 82, height: 82, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(width: 82, height: 82,
                      child: Icon(Icons.broken_image_outlined)),
                  )),
                  Positioned(top: 0, right: 0, child: Material(
                    color: Colors.black54, shape: const CircleBorder(),
                    child: IconButton(tooltip: 'Fotoğrafı kaldır', padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minHeight: 32, minWidth: 32),
                      icon: const Icon(Icons.close, size: 18, color: Colors.white),
                      onPressed: _picking ? null : () => setState(() => _photos.removeAt(i))),
                  )),
                ]),
            ]),
          ],
        ]), color: _paleBlue),
        const SizedBox(height: 14),
        _field('Tercih edilen usta', widget.mechanicName),
        _field('Servis tarihi', _dateText, onTap: _chooseDate),
        _field('Teslim seçeneği', _delivery, onTap: _chooseDelivery),
        Text('Seçilen örnek teklif: ${widget.price} ₺\nHizmet bedeli, ustanın incelemesinden sonra onayınıza sunulur.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.4)),
        const SizedBox(height: 8),
        const Text('Demo · Gerçek servis talebi gönderilmez.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        const SizedBox(height: 26),
        _primary('Talep Oluştur', _picking ? null : _submit),
      ],
    ),
  );

  Widget _sending() => ListView(
    key: const ValueKey('sending'),
    padding: const EdgeInsets.fromLTRB(24, 70, 24, 28),
    children: [
      const Align(alignment: Alignment.centerLeft, child: SizedBox(width: 38, height: 38,
        child: CircularProgressIndicator(color: AppColors.blue, strokeWidth: 3))),
      const SizedBox(height: 46),
      const Text('Ustanıza ulaşıyoruz...', style: TextStyle(color: AppColors.textPrimary,
        fontWeight: FontWeight.w800, fontSize: 29, height: 1.2)),
      const SizedBox(height: 20),
      const Text('Servis bilgileriniz hazırlanıyor. Lütfen bekleyin.\nDemo gönderim simülasyonu.',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 16, height: 1.45)),
      const SizedBox(height: 18),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(_vehicle, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text('$_service · $_dateText', style: const TextStyle(color: AppColors.textSecondary)),
      ])),
    ],
  );

  Widget _success() => ListView(
    key: const ValueKey('success'),
    padding: const EdgeInsets.fromLTRB(24, 52, 24, 28),
    children: [
      const Align(alignment: Alignment.centerLeft, child: Icon(Icons.check_rounded,
        color: AppColors.success, size: 68)),
      const SizedBox(height: 32),
      const Text('Aracınız için\nher şey hazır.', style: TextStyle(color: AppColors.textPrimary,
        fontSize: 32, height: 1.3, fontWeight: FontWeight.w800)),
      const SizedBox(height: 20),
      Text('${widget.mechanicName} için örnek servis talebin oluşturuldu. Gerçek bir bildirim gönderilmedi.',
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 16, height: 1.45)),
      const SizedBox(height: 18),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('TALEP NO · $_requestNumber', style: const TextStyle(color: AppColors.blue,
          fontSize: 12, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Text(_service == 'Periyodik Bakım' ? 'Periyodik bakım' : _service,
          style: const TextStyle(color: AppColors.textPrimary,
          fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Text('$_vehicle\n$_service\n$_dateText\n${widget.mechanicName}\n$_delivery\n${widget.price} ₺ · ${_photos.length} fotoğraf',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.5)),
      ])),
      const SizedBox(height: 18),
      _primary('Ana sayfaya dön', () => Navigator.of(context).pop(true), light: true),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.surface,
    appBar: AppBar(
      backgroundColor: AppColors.surface,
      leading: IconButton(tooltip: 'Geri', onPressed: () => Navigator.of(context).pop(false),
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20)),
      title: Text(const ['Servis talebi oluştur', 'Talep gönderiliyor', 'Talebiniz alındı'][_stage],
        style: const TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: SafeArea(top: false, child: switch (_stage) {
      0 => _form(),
      1 => _sending(),
      _ => _success(),
    }),
  );
}
