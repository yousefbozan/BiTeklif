import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/supabase/supabase_config.dart';
import 'package:king_auto/features/requests/data/demo_activity_store.dart';
import 'demo_valet_images.dart';
import 'demo_transport_image.dart';

const _surface = Color(0xFFF3F5F9);
const _navy = Color(0xFF111B2B);
const _blue = Color(0xFF2563EB);
const _pale = Color(0xFFE8EDFA);
const _muted = Color(0xFF697586);
const _green = Color(0xFF159447);
const _vehicle = 'Volkswagen Golf · 34 ABC 123';
const _services = ['Maslak Oto Bosch Car Service', 'İstinye Garage', 'Ayazağa Otomotiv'];
const _months = ['Ocak','Şubat','Mart','Nisan','Mayıs','Haziran','Temmuz','Ağustos','Eylül','Ekim','Kasım','Aralık'];
const _days = ['Pazartesi','Salı','Çarşamba','Perşembe','Cuma','Cumartesi','Pazar'];
const _slots = ['08.30','09.00','09.30','10.00','10.30','11.00'];
const _stages = ['Vale talebi oluşturuldu.','Sürücü görevlendirildi.','Araç teslim alındı.','Servise ulaştırıldı.','İşlem tamamlandı.','Araç sahibine teslim edildi.'];

bool get useDemoMobility =>
    !SupabaseConfig.useSupabaseValet && Firebase.apps.isEmpty;

void _openRequests(BuildContext context) {
  if (useDemoMobility) {
    context.go('/screen/21');
  } else {
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const DemoRequestsScreen()));
  }
}
String _dateText(DateTime d) => '${d.day} ${_months[d.month - 1]} ${_days[d.weekday - 1]}';
int _nextDemoId = DateTime.now().millisecondsSinceEpoch % 100000;
String _id(String prefix) => '$prefix-${(++_nextDemoId).toString().padLeft(5, '0')}';

void openDemoValet(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DemoValetFlow()));
}
void openDemoTransport(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DemoTransportScreen()));
}

Widget _heading(String text, {double size = 27, Color color = _navy}) => Text(text,
  style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, height: 1.25, color: color));
Widget _sub(String text, {Color color = _muted}) => Text(text,
  style: TextStyle(fontSize: 14, height: 1.45, color: color));
Widget _card(Widget child, {Color color = Colors.white, double padding = 16}) => Container(
  width: double.infinity, padding: EdgeInsets.all(padding),
  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(21)), child: child);
Widget _button(String title, VoidCallback? action, {bool light = false, bool arrow = false}) => SizedBox(
  width: double.infinity,
  child: FilledButton(
    onPressed: action,
    style: FilledButton.styleFrom(backgroundColor: light ? _pale : _blue,
      foregroundColor: light ? _blue : Colors.white, minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17))),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Flexible(child: Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
      if (arrow) ...[const SizedBox(width: 8), const Icon(Icons.arrow_forward_rounded, size: 19)],
    ]),
  ),
);
Widget _field(String label, String value, {VoidCallback? onTap}) => Material(
  color: Colors.white, borderRadius: BorderRadius.circular(17),
  child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(17), child: Padding(
    padding: const EdgeInsets.all(16), child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sub(label), const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.w500)),
      ])), if (onTap != null) const Icon(Icons.chevron_right, color: _muted),
    ]),
  )),
);
Widget _driver() => _card(Row(children: [
  ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.memory(driverBytes, width: 58, height: 58, fit: BoxFit.cover)),
  const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _heading('Mehmet Yılmaz', size: 17), const SizedBox(height: 4),
    _sub('★ 4,9 · 862 yolculuk · Demo sürücü'),
  ])),
]));
Widget _demoNote() => _sub('Demo rezervasyon · Gerçek sürücü, sigorta veya ödeme işlemi yapılmaz.');
Widget _spaced(List<Widget> children, {double gap = 16}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [for (var i = 0; i < children.length; i++) ...[if (i != 0) SizedBox(height: gap), children[i]]],
);

class DemoHomeMobilityCards extends StatelessWidget {
  const DemoHomeMobilityCards({super.key, required this.onValetTap});
  final VoidCallback onValetTap;
  @override
  Widget build(BuildContext context) => _spaced([
    _card(_spaced([
      _heading('Sanayiye gitmek zorunda değilsiniz.', size: 23, color: Colors.white),
      _sub('Aracınızı kapınızdan alalım.', color: const Color(0xFFB7D4E2)),
      _button('Vale hizmetini keşfet', onValetTap, arrow: true),
    ]), color: _navy),
    _card(_spaced([
      _heading('Siz işinize devam edin', size: 23),
      _sub('Aracın servisteyken seni işine ulaştıralım.'),
      _button('Ulaşım planla', () => openDemoTransport(context), light: true),
    ])),
  ]);
}

class DemoValetFlow extends StatefulWidget {
  const DemoValetFlow({super.key});
  @override
  State<DemoValetFlow> createState() => _DemoValetFlowState();
}

class _DemoValetFlowState extends State<DemoValetFlow> {
  int _step = 0, _address = 0;
  int _dateIndex = 0;
  String _slot = _slots.first, _service = _services.first, _reservation = '';
  final DateTime _firstDay = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 1));
  final _scroll = ScrollController();
  DateTime get _date => DateTime(_firstDay.year, _firstDay.month, _firstDay.day + _dateIndex);
  String get _when => '${_dateText(_date)} · $_slot';
  static const _addressNames = ['Ev', 'İş yeri'];
  static const _addresses = ['Büyükdere Cd. No: 18, D: 6\nMaslak, Sarıyer / İstanbul', 'Esentepe Mah. Büyükdere Cd. No: 120\nLevent, Şişli / İstanbul'];
  String get _addressText => '${_addressNames[_address]} · ${_addresses[_address].replaceAll('\n', ', ')}';
  @override
  void dispose() { _scroll.dispose(); super.dispose(); }
  void _go(int step) {
    setState(() => _step = step);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }
  void _back() { if (_step == 0) { Navigator.of(context).pop(); } else if (_step == 4) { Navigator.of(context).pop(); } else { _go(_step - 1); } }
  void _chooseAddress(int index) { setState(() => _address = index); _go(2); }
  Future<void> _chooseService() async {
    final result = await showModalBottomSheet<String>(context: context, builder: (ctx) => SafeArea(child: Column(
      mainAxisSize: MainAxisSize.min, children: [for (final service in _services) ListTile(
        title: Text(service), trailing: _service == service ? const Icon(Icons.check, color: _blue) : null,
        onTap: () => Navigator.pop(ctx, service),
      )],
    )));
    if (!mounted || result == null) return;
    setState(() => _service = result);
  }
  void _confirm() {
    if (_step != 3) return;
    _reservation = _id('VL');
    DemoActivityStore.add(DemoActivity(id: _reservation, kind: 'VALE REZERVASYONU',
      title: 'Kapıdan alım · $_when', subtitle: 'Mehmet Yılmaz · $_reservation · 650 ₺',
      detail: '$_vehicle\n$_addressText\n$_service\n$_when\nDemo rezervasyon; ödeme alınmadı.'));
    _go(4);
  }
  Widget _timeline({bool active = false}) => _spaced([
    for (var i = 0; i < _stages.length; i++) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (active) Icon(i < 2 ? Icons.circle : Icons.radio_button_unchecked, size: 15, color: i == 0 ? _green : i == 1 ? _blue : _muted)
      else Text('${i + 1}.', style: const TextStyle(color: _muted)),
      const SizedBox(width: 8), Expanded(child: Text(_stages[i], style: TextStyle(
        color: active && i == 0 ? _green : active && i == 1 ? _blue : _muted,
        fontWeight: active && i < 2 ? FontWeight.w600 : FontWeight.normal, fontSize: 15))),
    ]),
  ], gap: 7);
  Widget _intro() => _spaced([
    _heading('Aracınızı\nKapınızdan Alalım', size: 29),
    _sub('Güvenli alım, sigortalı yolculuk, kapında teslim.'),
    ClipRRect(borderRadius: BorderRadius.circular(20), child: Image.memory(carBytes, width: double.infinity, fit: BoxFit.cover)),
    _field('Alım adresi', _addressText, onTap: () => _go(1)),
    _field('Teslim adresi', _addressText, onTap: () => _go(1)),
    _field('Alım zamanı', _when, onTap: () => _go(2)),
    _field('Seçilen servis', _service, onTap: _chooseService),
    _card(_spaced([_heading('Gidiş–dönüş vale', size: 17), _heading('650 ₺', size: 31, color: _blue), _sub('Sigorta ve araç teslim tutanağı dahil (demo).')], gap: 12)),
    _heading('Sürücünüz', size: 21), _driver(),
    _card(_spaced([_heading('Dijital teslim kontrolü', size: 19),
      _sub('✓ Dış gövde fotoğrafları\n✓ Kilometre ve yakıt seviyesi\n✓ Anahtar ve kişisel eşya kontrolü')], gap: 10)),
    _heading('Vale süreci', size: 21), _timeline(), _demoNote(),
  ]);
  Widget _addressPage() => _spaced([
    _heading('Nereden alalım?', size: 29),
    ClipRRect(borderRadius: BorderRadius.circular(20), child: AspectRatio(aspectRatio: 2, child: Stack(fit: StackFit.expand, children: [
      const CustomPaint(painter: _DemoMapPainter()),
      Align(alignment: const Alignment(-0.64, 0.53), child: IconButton(tooltip: 'Ev adresini seç', onPressed: () => _chooseAddress(0), icon: const Icon(Icons.location_on, color: _blue, size: 31))),
      Align(alignment: const Alignment(0.68, -0.55), child: IconButton(tooltip: 'İş yeri adresini seç', onPressed: () => _chooseAddress(1), icon: const Icon(Icons.location_on, color: _navy, size: 31))),
      const Positioned(bottom: 5, right: 8, child: Text('Demo harita', style: TextStyle(fontSize: 10, color: _muted))),
    ]))),
    for (var i = 0; i < _addressNames.length; i++) Material(color: _address == i ? _pale : Colors.white,
      borderRadius: BorderRadius.circular(20), child: InkWell(borderRadius: BorderRadius.circular(20), onTap: () => _chooseAddress(i), child: Padding(
        padding: const EdgeInsets.all(17), child: _spaced([
          Row(children: [Icon(_address == i ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 18, color: _address == i ? _blue : _navy), const SizedBox(width: 8), _heading(_addressNames[i], size: 18, color: _address == i ? _blue : _navy)]),
          _sub(_addresses[i]),
        ], gap: 12),
      ))),
    _sub('Teslimat, işlem tamamlandıktan sonra aynı adrese yapılacak.'),
  ]);
  Widget _choice(String text, bool selected, VoidCallback onTap) => Material(
    color: selected ? _pale : Colors.white, borderRadius: BorderRadius.circular(14),
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14), child: Container(
      alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 12),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: selected ? _blue : Colors.transparent)),
      child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: selected ? _blue : _muted, fontSize: 15, fontWeight: FontWeight.w600)),
    )),
  );
  Widget _timePage() => _spaced([
    _heading('Sana uygun zamanı seç.', size: 28),
    Text('${_months[_date.month - 1]} ${_date.year}'.toUpperCase(), style: const TextStyle(color: _blue, fontWeight: FontWeight.w700)),
    Row(children: [for (var i = 0; i < 4; i++) ...[if (i != 0) const SizedBox(width: 8), Expanded(child: _dayChoice(i))]]),
    _heading('Uygun saatler', size: 21),
    for (var row = 0; row < 2; row++) Row(children: [for (var col = 0; col < 3; col++) ...[
      if (col != 0) const SizedBox(width: 8), Expanded(child: _slotChoice(row * 3 + col)),
    ]]),
    _card(_spaced([_heading('✓ Seçiminiz', size: 16, color: _green), _heading(_when, size: 21), _sub('Demo saat seçimi. Gerçek sürücü müsaitliği sorgulanmaz.')], gap: 12)),
  ]);
  Widget _dayChoice(int i) {
    final date = DateTime(_firstDay.year, _firstDay.month, _firstDay.day + i);
    return _choice('${date.day}\n${_days[date.weekday - 1].substring(0, 3)}', i == _dateIndex, () => setState(() => _dateIndex = i));
  }
  Widget _slotChoice(int i) => _choice(_slots[i], _slot == _slots[i], () => setState(() => _slot = _slots[i]));
  Widget _priceLine(String label, String value, {bool total = false, Color color = _navy}) => Row(children: [
    Expanded(child: Text(label, style: TextStyle(color: total ? _navy : _muted, fontSize: total ? 19 : 15, fontWeight: total ? FontWeight.w700 : FontWeight.normal))),
    Text(value, style: TextStyle(color: color, fontSize: total ? 26 : 17, fontWeight: FontWeight.w700)),
  ]);
  Widget _review() => _spaced([
    _heading('Son bir kontrol.', size: 29),
    _card(_spaced([_heading('VALE · GİDİŞ–DÖNÜŞ', size: 13, color: _blue), _heading('Adresiniz → Servis → Adresiniz', size: 21), _sub('$_when\n$_vehicle\n$_addressText\n$_service')], gap: 12)),
    _driver(),
    _card(_spaced([_priceLine('Vale hizmet bedeli','650 ₺'), _priceLine('Sigorta ve güvence','Dahil', color: _green), _priceLine('Toplam','650 ₺', total: true, color: _blue)], gap: 14)),
    _sub('Örnek kart: Visa •••• 4242. Alımdan 2 saat öncesine kadar ücretsiz iptal (demo).'),
    _sub('Onayladığınızda yalnızca bu oturumda bir demo rezervasyonu oluşturulur.'),
    _demoNote(),
  ]);
  Widget _success() => _spaced([
    const SizedBox(height: 30), const Icon(Icons.check_rounded, size: 66, color: _green),
    _heading('Aracınız emin ellerde.', size: 29),
    _sub('$_when için demo rezervasyonun oluşturuldu.\nRezervasyon no: $_reservation'),
    _driver(), _card(_timeline(active: true)),
    _sub('Sürücü bilgileri ve dijital teslim tutanağı Taleplerim’de.'), _demoNote(),
  ]);
  @override
  Widget build(BuildContext context) {
    const titles = ['Vale hizmeti','Alım adresi seç','Alım zamanı seç','Rezervasyonu onayla','Vale rezervasyonunuz'];
    return PopScope(canPop: _step == 0 || _step == 4, onPopInvokedWithResult: (didPop, result) { if (!didPop) _back(); }, child: Scaffold(
      backgroundColor: _surface,
      appBar: AppBar(backgroundColor: _surface, foregroundColor: _navy, centerTitle: false, title: _heading(titles[_step], size: 20), leading: IconButton(onPressed: _back, icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20), tooltip: 'Geri')),
      body: SafeArea(child: ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(24, 22, 24, 24), children: [switch (_step) {0 => _intro(),1 => _addressPage(),2 => _timePage(),3 => _review(),_ => _success()}])),
      bottomNavigationBar: _step == 1 ? null : SafeArea(minimum: const EdgeInsets.fromLTRB(24, 8, 24, 20), child: switch (_step) {
        0 => _button('Alım adresini seç', () => _go(1), arrow: true),
        2 => _button('Zamanı onayla', () => _go(3), arrow: true),
        3 => _button('650 ₺ · Rezervasyonu Onayla', _confirm),
        _ => _button('Taleplerimi görüntüle', () => _openRequests(context)),
      }),
    ));
  }
}

class _DemoMapPainter extends CustomPainter {
  const _DemoMapPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE5EAEE));
    final road = Paint()..color = Colors.white..strokeWidth = 12;
    for (final x in [.13,.38,.65,.88]) { canvas.drawLine(Offset(w*x,0), Offset(w*x,h),road); }
    for (final y in [.17,.5,.84]) { canvas.drawLine(Offset(0,h*y),Offset(w,h*y),road); }
    final path = Path()..moveTo(w*.18,h*.765)..lineTo(w*.38,h*.765)..lineTo(w*.38,h*.5)..lineTo(w*.65,h*.5)..lineTo(w*.65,h*.225)..lineTo(w*.84,h*.225);
    canvas.drawPath(path,Paint()..color=_blue..style=PaintingStyle.stroke..strokeWidth=5..strokeJoin=StrokeJoin.round..strokeCap=StrokeCap.round);
    for (final entry in [('MASLAK', Offset(w*.045,h*.05)),('LEVENT', Offset(w*.68,h*.88))]) {
      final p=TextPainter(text: TextSpan(text: entry.$1, style: const TextStyle(color: _muted,fontSize: 10,fontWeight: FontWeight.w600)),textDirection: TextDirection.ltr)..layout();
      p.paint(canvas,entry.$2);
    }
  }
  @override bool shouldRepaint(covariant _DemoMapPainter oldDelegate) => false;
}

class DemoTransportScreen extends StatefulWidget {
  const DemoTransportScreen({super.key});
  @override
  State<DemoTransportScreen> createState() => _DemoTransportScreenState();
}

class _DemoTransportScreenState extends State<DemoTransportScreen> {
  static const _homeAddress = 'Ev · Büyükdere Cd. No: 18, Maslak';
  static const _workAddress = 'İş yeri · Levent';
  static const _workDetail = 'Esentepe Mah. Büyükdere Cd. No: 120\nŞişli / İstanbul';
  static const _homeDetail = 'Büyükdere Cd. No: 18, D: 6\nMaslak, Sarıyer / İstanbul';
  final _scroll = ScrollController();
  final _search = TextEditingController();
  final DateTime _firstDay = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 1));
  int _step = 0, _dateIndex = 0, _timeBackStep = 0;
  bool _editingOrigin = false;
  String _origin = _homeAddress, _destination = _workAddress;
  String _slot = _slots.first, _returnSlot = '18.30', _reservation = '';
  String _pendingAddress = '';
  DateTime get _date => DateTime(_firstDay.year, _firstDay.month, _firstDay.day + _dateIndex);
  String get _when => '${_dateText(_date)} · $_slot';
  bool get _sampleRoute => _origin == _homeAddress && _destination == _workAddress;
  String _short(String address) => address == _homeAddress ? 'Ev' : address;
  String get _route => '${_short(_origin)} → ${_short(_destination)}';
  String get _returnRoute => '${_short(_destination)} → ${_short(_origin)}';
  String get _routeInfo => _sampleRoute ? '6,2 km · Her yön yaklaşık 18 dk. (demo)' : 'Mesafe ve süre canlı olarak hesaplanmaz.';

  @override
  void dispose() { _scroll.dispose(); _search.dispose(); super.dispose(); }

  void _go(int step) {
    if (step == 2 && _step < 2) _timeBackStep = _step;
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }
  void _home() {
    // This flow is opened by openDemoTransport via Navigator.push.
    // PopScope blocks system back on the success step, not an explicit pop.
    Navigator.of(context).pop();
  }
  void _back() {
    if (_step == 0) { Navigator.of(context).pop(); }
    else if (_step == 4) { _home(); }
    else if (_step == 2) { _go(_timeBackStep); }
    else { _go(_step - 1); }
  }
  void _openAddress(bool origin) {
    _editingOrigin = origin;
    _pendingAddress = origin ? _origin : _destination;
    _search.text = _pendingAddress == _workAddress ? 'Levent, İstanbul' : _pendingAddress == _homeAddress ? 'Maslak, İstanbul' : _pendingAddress;
    _go(1);
  }
  void _acceptAddress() {
    if (_pendingAddress.trim().isEmpty) return;
    final other = _editingOrigin ? _destination : _origin;
    if (_pendingAddress.trim().toLowerCase() == other.trim().toLowerCase()) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Başlangıç ve varış adresleri farklı olmalıdır.')));
      return;
    }
    if (_editingOrigin) { _origin = _pendingAddress; } else { _destination = _pendingAddress; }
    _go(2);
  }
  String _normalize(String text) => text.toLowerCase().replaceAll('ı', 'i').replaceAll('İ', 'i').trim();
  bool _matches(String address, String detail) {
    final q = _normalize(_search.text);
    return q.isEmpty || q.split(RegExp(r'[,\s]+')).every((part) => _normalize('$address $detail İstanbul').contains(part));
  }
  Widget _map() => ClipRRect(borderRadius: BorderRadius.circular(20), child: AspectRatio(
    aspectRatio: 2.0, child: Stack(fit: StackFit.expand, children: [
      CustomPaint(painter: _TransportMapPainter(sampleRoute: _sampleRoute)),
      const Positioned(bottom: 5, right: 8, child: Text('Şematik demo harita', style: TextStyle(fontSize: 10, color: _muted))),
    ]),
  ));
  Widget _price() => _card(_spaced([
    _heading('Gidiş–dönüş ulaşım', size: 18),
    _heading('480 ₺', size: 32, color: _blue),
    _sub('Alım · Varış noktasına bırakma · Dönüş'),
  ], gap: 12));
  Widget _intro() => _spaced([
    _heading('Siz İşinize\nDevam Edin', size: 30),
    _sub('Aracınız serviste. Hayatınız durmasın.'),
    ClipRRect(borderRadius: BorderRadius.circular(20), child: AspectRatio(aspectRatio: 2.05, child: Image.memory(transportCarBytes, fit: BoxFit.cover))),
    _map(),
    _field('Nereden?', _origin, onTap: () => _openAddress(true)),
    _field('Nereye?', _destination, onTap: () => _openAddress(false)),
    _field('Gidiş / dönüş', '${_dateText(_date)} · $_slot / $_returnSlot', onTap: () => _go(2)),
    _price(), _driver(), _demoNote(),
  ]);
  Widget _addressOption(String address, String detail, {String? extra}) {
    final selected = address == _pendingAddress;
    return Material(color: selected ? _pale : Colors.white, borderRadius: BorderRadius.circular(20), child: InkWell(
      borderRadius: BorderRadius.circular(20), onTap: () => setState(() => _pendingAddress = address),
      child: Padding(padding: const EdgeInsets.all(17), child: _spaced([
        Row(children: [Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 18, color: selected ? _blue : _muted), const SizedBox(width: 9), Expanded(child: _heading(address, size: 18, color: selected ? _blue : _navy))]),
        _sub(detail), if (extra != null) _sub(extra, color: _blue),
      ], gap: 10)),
    ));
  }
  Widget _addressPage() {
    final homeMatches = _matches(_homeAddress, _homeDetail);
    final workMatches = _matches(_workAddress, _workDetail);
    final typed = _search.text.trim();
    final showCustom = typed.isNotEmpty && !homeMatches && !workMatches;
    return _spaced([
      _heading(_editingOrigin ? 'Nereden alalım?' : 'Nereye gidiyorsunuz?', size: 29),
      _card(TextField(controller: _search, onChanged: (_) => setState(() => _pendingAddress = ''),
        textInputAction: TextInputAction.search,
        decoration: const InputDecoration(labelText: 'Adres ara', suffixIcon: Icon(Icons.search), border: InputBorder.none))),
      _map(),
      if (homeMatches) _addressOption(_homeAddress, _homeDetail),
      if (workMatches) _addressOption(_workAddress, _workDetail, extra: _sampleRoute ? '6,2 km · Yaklaşık 18 dk. (demo)' : null),
      if (showCustom) _addressOption(typed, 'Elle girilen adres · Harita doğrulaması yapılmaz.'),
      if (_pendingAddress.isNotEmpty && !homeMatches && !workMatches && !showCustom) _sub('Seçilen adres: $_pendingAddress'),
      _sub('✓ İş çıkışı dönüş yolculuğu dahil', color: _green),
      _sub('Adres araması demo kayıtlarında yapılır. Yeni adresi elle de girebilirsiniz.'),
    ]);
  }
  Widget _choice(String text, bool selected, VoidCallback action) => Material(
    color: selected ? _pale : Colors.white, borderRadius: BorderRadius.circular(15),
    child: InkWell(onTap: action, borderRadius: BorderRadius.circular(15), child: Container(
      alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 13),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: selected ? _blue : Colors.transparent)),
      child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: selected ? _blue : _muted, fontSize: 16, fontWeight: FontWeight.w600)),
    )),
  );
  Future<void> _pickReturn() async {
    final parts = _returnSlot.split('.');
    final selected = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])));
    if (!mounted || selected == null) return;
    final outParts = _slot.split('.');
    if (selected.hour * 60 + selected.minute <= int.parse(outParts[0]) * 60 + int.parse(outParts[1])) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dönüş saati gidişten sonra olmalıdır.'))); return;
    }
    setState(() => _returnSlot = '${selected.hour.toString().padLeft(2, '0')}.${selected.minute.toString().padLeft(2, '0')}');
  }
  void _setSlot(String slot) {
    setState(() {
      _slot = slot;
      if (_returnSlot.compareTo(_slot) <= 0) _returnSlot = '18.30';
    });
  }
  Widget _timePage() => _spaced([
    _heading('Sana uygun zamanı seç.', size: 29),
    Text('${_months[_date.month - 1]} ${_date.year}'.toUpperCase(), style: const TextStyle(color: _blue, fontWeight: FontWeight.w700)),
    Row(children: [for (var i = 0; i < 4; i++) ...[
      if (i > 0) const SizedBox(width: 9), Expanded(child: _dayChoice(i)),
    ]]),
    _heading('Uygun saatler', size: 22),
    for (var row = 0; row < 2; row++) Row(children: [for (var col = 0; col < 3; col++) ...[
      if (col > 0) const SizedBox(width: 9), Expanded(child: _choice(_slots[row * 3 + col], _slot == _slots[row * 3 + col], () => _setSlot(_slots[row * 3 + col]))),
    ]]),
    _card(_spaced([
      _heading('✓ Seçiminiz', size: 16, color: _green), _heading(_when, size: 21),
      InkWell(onTap: _pickReturn, child: Row(children: [Expanded(child: _sub('Dönüş yolculuğu: Aynı gün $_returnSlot')), const Icon(Icons.edit_outlined, size: 17, color: _blue)])),
    ], gap: 12)),
  ]);
  Widget _dayChoice(int i) {
    final d = DateTime(_firstDay.year, _firstDay.month, _firstDay.day + i);
    return _choice('${d.day}\n${_days[d.weekday - 1].substring(0, 3)}', i == _dateIndex, () => setState(() => _dateIndex = i));
  }
  Widget _review() => _spaced([
    _heading('Günün planı hazır.', size: 29), _map(),
    _card(_spaced([_heading(_route, size: 22), _sub('Gidiş: $_when\nDönüş: Aynı gün $_returnSlot\n$_routeInfo')], gap: 12)),
    _driver(),
    _card(_spaced([Row(children: [Expanded(child: _heading('Gidiş–dönüş toplam', size: 19)), _heading('480 ₺', size: 29, color: _blue)]), _sub('Visa •••• 4242 · Ek ücret yok (demo)')], gap: 12)),
    _sub('Başlamadan 1 saat öncesine kadar ücretsiz iptal (örnek koşul).'), _demoNote(),
  ]);
  void _confirm() {
    if (_step != 3 || _reservation.isNotEmpty) return;
    final id = _id('UL');
    _reservation = id;
    DemoActivityStore.add(DemoActivity(id: id, kind: 'ULAŞIM REZERVASYONU',
      title: 'Gidiş–dönüş · $_when', subtitle: '$_route · $id · 480 ₺',
      detail: 'Gidiş: $_when\nDönüş: Aynı gün $_returnSlot\n$_origin → $_destination\n$_destination → $_origin\nMehmet Yılmaz · 480 ₺\nDemo rezervasyon, ödeme alınmadı.'));
    _go(4);
  }
  Widget _success() => _spaced([
    const SizedBox(height: 12), const Icon(Icons.check_rounded, size: 66, color: _green),
    _heading('Siz işinize bakın.\nYolculuğunuz hazır.', size: 30),
    _sub('$_when için $_origin adresinden demo yolculuğunuz oluşturuldu.'), _map(),
    _card(_spaced([_heading('Gidiş · $_slot', size: 21), _sub(_route), _heading('Dönüş · $_returnSlot', size: 21), _sub(_returnRoute)], gap: 12)),
    _sub('Rezervasyon no: $_reservation · 480 ₺', color: _blue), _demoNote(),
  ]);
  @override
  Widget build(BuildContext context) {
    final titles = ['Müşteri ulaşımı', _editingOrigin ? 'Alım noktası' : 'Varış noktası', 'Ulaşım zamanı', 'Yolculuğunu onayla', 'Yolculuğunuz hazır'];
    return PopScope(canPop: _step == 0, onPopInvokedWithResult: (didPop, result) { if (!didPop) _back(); }, child: Scaffold(
      backgroundColor: _surface,
      appBar: AppBar(backgroundColor: _surface, foregroundColor: _navy, centerTitle: false, title: _heading(titles[_step], size: 20), leading: IconButton(onPressed: _back, icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20), tooltip: 'Geri')),
      body: SafeArea(child: ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(24, 22, 24, 24), children: [switch (_step) {0 => _intro(), 1 => _addressPage(), 2 => _timePage(), 3 => _review(), _ => _success()}])),
      bottomNavigationBar: SafeArea(minimum: const EdgeInsets.fromLTRB(24, 8, 24, 20), child: switch (_step) {
        0 => _button('Varış noktası seç', () => _openAddress(false), arrow: true),
        1 => _button('Bu adrese git', _pendingAddress.trim().isEmpty ? null : _acceptAddress, arrow: true),
        2 => _button('Gidiş ve dönüşü onayla', () => _go(3)),
        3 => _button('480 ₺ · Yolculuğu Onayla', _confirm),
        _ => _button('Ana sayfaya dön', _home),
      }),
    ));
  }
}

class _TransportMapPainter extends CustomPainter {
  const _TransportMapPainter({required this.sampleRoute});
  final bool sampleRoute;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE5EAEE));
    final road = Paint()..color = Colors.white..strokeWidth = 13;
    for (final x in [.13, .38, .65, .88]) { canvas.drawLine(Offset(w*x, 0), Offset(w*x, h), road); }
    for (final y in [.17, .5, .84]) { canvas.drawLine(Offset(0, h*y), Offset(w, h*y), road); }
    final start = Offset(w*.18, h*.765), end = Offset(w*.84, h*.225);
    final path = Path()..moveTo(start.dx, start.dy)..lineTo(w*.38, start.dy)..lineTo(w*.38, h*.5)..lineTo(w*.65, h*.5)..lineTo(w*.65, end.dy)..lineTo(end.dx, end.dy);
    canvas.drawPath(path, Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 5..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round);
    for (final marker in [(start, _blue), (end, _navy)]) {
      canvas.drawCircle(marker.$1, 9, Paint()..color = Colors.white);
      canvas.drawCircle(marker.$1, 6, Paint()..color = marker.$2);
    }
    for (final label in [(sampleRoute ? 'MASLAK' : 'ALIM', Offset(w*.045,h*.05)), (sampleRoute ? 'LEVENT' : 'VARIŞ', Offset(w*.68,h*.88))]) {
      final p = TextPainter(text: TextSpan(text: label.$1, style: const TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w600)), textDirection: TextDirection.ltr)..layout();
      p.paint(canvas, label.$2); p.dispose();
    }
  }
  @override
  bool shouldRepaint(covariant _TransportMapPainter oldDelegate) => oldDelegate.sampleRoute != sampleRoute;
}

class DemoRequestsScreen extends StatefulWidget {
  const DemoRequestsScreen({super.key});
  @override
  State<DemoRequestsScreen> createState() => _DemoRequestsScreenState();
}
class _DemoRequestsScreenState extends State<DemoRequestsScreen> {
  bool _history = false;
  static const _sample = [
    DemoActivity(id: 'AM-2026-1831', kind: 'ONAYINIZ BEKLENİYOR', title: 'Periyodik bakım ve fren kontrolü', subtitle: 'Volkswagen Golf · 34 ABC 123\nMaslak Oto · AM-2026-1831', detail: 'Örnek talep: Ustanız ek işlem için onayınızı bekliyor.'),
    DemoActivity(id: 'AM-2026-1842', kind: 'SERVİS ONAYI BEKLENİYOR', title: 'Periyodik bakım', subtitle: '24 Kasım · 09.00 · AM-2026-1842', detail: 'Örnek geçmiş tasarım verisi; gerçek servis talebi değildir.'),
  ];
  void _detail(DemoActivity entry) {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(title: Text(entry.title), content: SingleChildScrollView(child: Text('${entry.kind}\n${entry.id}\n\n${entry.detail}')), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat'))]));
  }
  Widget _entry(DemoActivity entry) {
    final dark = entry.kind == 'ONAYINIZ BEKLENİYOR';
    return Material(color: dark ? _navy : Colors.white, borderRadius: BorderRadius.circular(21), child: InkWell(
      borderRadius: BorderRadius.circular(21), onTap: () => _detail(entry), child: Padding(padding: const EdgeInsets.all(17), child: _spaced([
        _heading('${dark ? '● ' : ''}${entry.kind}', size: 12, color: dark ? const Color(0xFFF5A623) : _blue),
        _heading(entry.title, size: 20, color: dark ? Colors.white : _navy),
        _sub(entry.subtitle, color: dark ? const Color(0xFFB7C5D5) : _muted),
        if (dark) _sub('Ustanız ek işlem için onayınızı bekliyor. →', color: const Color(0xFF23C5DC)),
      ], gap: 12)),
    ));
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: _surface,
    appBar: AppBar(backgroundColor: _surface, foregroundColor: _navy, centerTitle: false, title: _heading('Taleplerim', size: 20), leading: IconButton(onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20))),
    body: SafeArea(child: ValueListenableBuilder<List<DemoActivity>>(valueListenable: DemoActivityStore.entries, builder: (context, entries, _) {
      final active = [..._sample, ...entries.where((e) => !e.completed)];
      final history = entries.where((e) => e.completed).toList();
      final visible = _history ? history : active;
      return ListView(padding: const EdgeInsets.all(24), children: [
        Row(children: [Expanded(child: TextButton(onPressed: () => setState(() => _history = false), child: Text('Devam eden · ${active.length}', style: TextStyle(color: !_history ? _blue : _muted, fontWeight: FontWeight.w700)))), Expanded(child: TextButton(onPressed: () => setState(() => _history = true), child: Text('Geçmiş', style: TextStyle(color: _history ? _blue : _muted, fontWeight: FontWeight.w700))))]),
        const SizedBox(height: 10),
        for (final entry in visible) ...[_entry(entry), const SizedBox(height: 16)],
        if (visible.isEmpty) _card(_sub('Henüz tamamlanmış talep yok.')),
        _sub('Demo veriler · Yeni talepler yalnızca uygulama açıkken saklanır.'),
      ]);
    })));
}
